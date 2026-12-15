use std::io;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};

use application::ports::BoxFuture;
use tokio::io::{AsyncRead, AsyncReadExt, AsyncSeek, AsyncSeekExt, AsyncWriteExt};
use tokio::net::{TcpListener, TcpStream};
use tokio::task::{JoinHandle, JoinSet};
use url::form_urlencoded::byte_serialize;

use super::range_header::{Wanted, wanted};

const MAX_REQUEST_BYTES: usize = 16 * 1024;
const CHUNK_BYTES: usize = 64 * 1024;

pub trait MediaReader: AsyncRead + AsyncSeek + Unpin + Send {}

impl<T: AsyncRead + AsyncSeek + Unpin + Send> MediaReader for T {}

pub type OpenMedia =
    Arc<dyn Fn() -> BoxFuture<'static, io::Result<Box<dyn MediaReader>>> + Send + Sync>;

#[derive(Clone)]
pub struct Served {
    pub open: OpenMedia,
    pub len: u64,
    pub mime: &'static str,
    pub read_at: Arc<AtomicU64>,
}

pub struct LocalStream {
    port: u16,
    name: String,
    task: JoinHandle<()>,
}

async fn read_request(socket: &mut TcpStream) -> io::Result<String> {
    let mut request = Vec::new();
    let mut buffer = [0u8; 2048];
    while !request.windows(4).any(|window| window == b"\r\n\r\n") {
        let read = socket.read(&mut buffer).await?;
        if read == 0 || request.len() > MAX_REQUEST_BYTES {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "incomplete request",
            ));
        }
        request.extend_from_slice(&buffer[..read]);
    }
    Ok(String::from_utf8_lossy(&request).into_owned())
}

fn range_of(request: &str) -> Option<&str> {
    request.lines().find_map(|line| {
        let (name, value) = line.split_once(':')?;
        name.trim()
            .eq_ignore_ascii_case("range")
            .then_some(value.trim())
    })
}

async fn answer(mut socket: TcpStream, served: Served) -> io::Result<()> {
    let request = read_request(&mut socket).await?;
    let head_only = request.starts_with("HEAD ");
    let common = format!(
        "Content-Type: {}\r\nAccept-Ranges: bytes\r\nConnection: close\r\n",
        served.mime
    );
    let (status, start, length, extra) = match wanted(range_of(&request), served.len) {
        Wanted::Whole => ("200 OK", 0, served.len, String::new()),
        Wanted::Part(range) => (
            "206 Partial Content",
            range.start,
            range.len(),
            format!(
                "Content-Range: bytes {}-{}/{}\r\n",
                range.start, range.end, served.len
            ),
        ),
        Wanted::Unsatisfiable => {
            let refusal = format!(
                "HTTP/1.1 416 Range Not Satisfiable\r\nContent-Range: bytes */{}\r\nContent-Length: 0\r\n{common}\r\n",
                served.len
            );
            return socket.write_all(refusal.as_bytes()).await;
        }
    };
    let head = format!("HTTP/1.1 {status}\r\nContent-Length: {length}\r\n{extra}{common}\r\n");
    socket.write_all(head.as_bytes()).await?;
    if head_only || length == 0 {
        return Ok(());
    }
    let mut media = (served.open)().await?;
    media.seek(io::SeekFrom::Start(start)).await?;
    let mut sent = 0u64;
    let mut buffer = vec![0u8; CHUNK_BYTES];
    while sent < length {
        let want = (length - sent).min(CHUNK_BYTES as u64) as usize;
        let read = media.read(&mut buffer[..want]).await?;
        if read == 0 {
            break;
        }
        socket.write_all(&buffer[..read]).await?;
        sent += read as u64;
        served.read_at.fetch_max(start + sent, Ordering::SeqCst);
    }
    socket.flush().await
}

impl LocalStream {
    pub async fn serve(served: Served, name: &str) -> io::Result<Self> {
        let listener = TcpListener::bind(("127.0.0.1", 0)).await?;
        let port = listener.local_addr()?.port();
        let task = tokio::spawn(async move {
            let mut connections = JoinSet::new();
            while let Ok((socket, _)) = listener.accept().await {
                connections.spawn(answer(socket, served.clone()));
                while connections.try_join_next().is_some() {}
            }
        });
        let name: String = byte_serialize(name.as_bytes()).collect();
        Ok(Self { port, name, task })
    }

    pub fn url(&self) -> String {
        format!("http://127.0.0.1:{}/{}", self.port, self.name)
    }

    pub fn close(&self) {
        self.task.abort();
    }
}

impl Drop for LocalStream {
    fn drop(&mut self) {
        self.task.abort();
    }
}

#[cfg(test)]
mod tests;
