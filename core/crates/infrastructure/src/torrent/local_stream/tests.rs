use std::io::Cursor;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};

use tokio::io::{AsyncReadExt, AsyncWriteExt};
use tokio::net::TcpStream;

use super::{LocalStream, MediaReader, OpenMedia, Served};

fn served(bytes: Vec<u8>) -> Served {
    let len = bytes.len() as u64;
    let shared = Arc::new(bytes);
    let open: OpenMedia = Arc::new(move || {
        let data = shared.clone();
        Box::pin(async move { Ok(Box::new(Cursor::new((*data).clone())) as Box<dyn MediaReader>) })
    });
    Served {
        open,
        len,
        mime: "video/x-matroska",
        read_at: Arc::new(AtomicU64::new(0)),
    }
}

async fn ask(stream: &LocalStream, request: &str) -> Vec<u8> {
    let port: u16 = stream
        .url()
        .split(':')
        .nth(2)
        .unwrap()
        .split('/')
        .next()
        .unwrap()
        .parse()
        .unwrap();
    let mut socket = TcpStream::connect(("127.0.0.1", port)).await.unwrap();
    socket.write_all(request.as_bytes()).await.unwrap();
    let mut answer = Vec::new();
    socket.read_to_end(&mut answer).await.unwrap();
    answer
}

fn split(answer: &[u8]) -> (String, Vec<u8>) {
    let at = answer
        .windows(4)
        .position(|window| window == b"\r\n\r\n")
        .unwrap();
    (
        String::from_utf8_lossy(&answer[..at]).into_owned(),
        answer[at + 4..].to_vec(),
    )
}

#[tokio::test]
async fn a_range_request_gets_exactly_those_bytes() {
    let data: Vec<u8> = (0..=255u8).cycle().take(200_000).collect();
    let file = served(data.clone());
    let read_at = file.read_at.clone();
    let stream = LocalStream::serve(file, "Show - 01.mkv").await.unwrap();
    assert!(stream.url().starts_with("http://127.0.0.1:"));
    assert!(stream.url().ends_with("/Show+-+01.mkv"));
    let (head, body) =
        split(&ask(&stream, "GET /x HTTP/1.1\r\nRange: bytes=100-199\r\n\r\n").await);
    assert!(head.starts_with("HTTP/1.1 206"));
    assert!(head.contains("Content-Range: bytes 100-199/200000"));
    assert!(head.contains("Accept-Ranges: bytes"));
    assert_eq!(body, data[100..200]);
    assert_eq!(read_at.load(Ordering::SeqCst), 200);
    ask(
        &stream,
        "GET /x HTTP/1.1\r\nRange: bytes=199000-199999\r\n\r\n",
    )
    .await;
    ask(&stream, "GET /x HTTP/1.1\r\nRange: bytes=300-399\r\n\r\n").await;
    assert_eq!(read_at.load(Ordering::SeqCst), 400);
}

#[tokio::test]
async fn a_whole_request_and_a_head_request_are_answered() {
    let stream = LocalStream::serve(served(vec![7u8; 5_000]), "a.mkv")
        .await
        .unwrap();
    let (head, body) = split(&ask(&stream, "GET / HTTP/1.1\r\n\r\n").await);
    assert!(head.starts_with("HTTP/1.1 200") && head.contains("Content-Length: 5000"));
    assert_eq!(body.len(), 5_000);
    let (head, body) = split(&ask(&stream, "HEAD / HTTP/1.1\r\nrange: bytes=-10\r\n\r\n").await);
    assert!(head.contains("Content-Range: bytes 4990-4999/5000"));
    assert!(body.is_empty());
}

#[tokio::test]
async fn an_impossible_range_is_refused_and_closing_stops_the_server() {
    let stream = LocalStream::serve(served(vec![1u8; 10]), "a.mkv")
        .await
        .unwrap();
    let (head, _) = split(&ask(&stream, "GET / HTTP/1.1\r\nRange: bytes=50-\r\n\r\n").await);
    assert!(head.starts_with("HTTP/1.1 416"));
    let port: u16 = stream
        .url()
        .split(':')
        .nth(2)
        .unwrap()
        .split('/')
        .next()
        .unwrap()
        .parse()
        .unwrap();
    stream.close();
    tokio::time::sleep(std::time::Duration::from_millis(50)).await;
    assert!(TcpStream::connect(("127.0.0.1", port)).await.is_err());
}
