use std::io::{self, Read, Seek, SeekFrom};
use std::sync::Arc;
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::time::Duration;

use tokio::io::{AsyncRead, AsyncReadExt, AsyncSeek, AsyncSeekExt};
use tokio::runtime::Handle;

const WAIT_STEP: Duration = Duration::from_millis(300);

pub struct BlockingStream<S> {
    runtime: Handle,
    inner: S,
    position: u64,
    player_at: Arc<AtomicU64>,
    lead: u64,
    stop: Arc<AtomicBool>,
}

impl<S> BlockingStream<S> {
    pub fn new(
        runtime: Handle,
        inner: S,
        player_at: Arc<AtomicU64>,
        lead: u64,
        stop: Arc<AtomicBool>,
    ) -> Self {
        Self {
            runtime,
            inner,
            position: 0,
            player_at,
            lead,
            stop,
        }
    }

    fn stopped(&self) -> io::Result<()> {
        if self.stop.load(Ordering::SeqCst) {
            return Err(closed_error());
        }
        Ok(())
    }
}

fn closed_error() -> io::Error {
    io::Error::new(io::ErrorKind::UnexpectedEof, "the torrent was closed")
}

async fn closed(stop: Arc<AtomicBool>) {
    while !stop.load(Ordering::SeqCst) {
        tokio::time::sleep(WAIT_STEP).await;
    }
}

impl<S: AsyncRead + Unpin> Read for BlockingStream<S> {
    fn read(&mut self, buffer: &mut [u8]) -> io::Result<usize> {
        while self.position > self.player_at.load(Ordering::SeqCst) + self.lead {
            self.stopped()?;
            std::thread::sleep(WAIT_STEP);
        }
        self.stopped()?;
        let (inner, stop) = (&mut self.inner, self.stop.clone());
        let read = self.runtime.block_on(async move {
            tokio::select! {
                read = inner.read(buffer) => read,
                () = closed(stop) => Err(closed_error()),
            }
        })?;
        self.position += read as u64;
        Ok(read)
    }
}

impl<S: AsyncSeek + Unpin> Seek for BlockingStream<S> {
    fn seek(&mut self, to: SeekFrom) -> io::Result<u64> {
        self.stopped()?;
        self.position = self.runtime.block_on(self.inner.seek(to))?;
        Ok(self.position)
    }
}

#[cfg(test)]
mod tests {
    use std::io::{Cursor, Read, Seek, SeekFrom};
    use std::sync::Arc;
    use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};

    use super::BlockingStream;

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn the_reader_waits_behind_the_player_and_stops_when_closed() {
        let player = Arc::new(AtomicU64::new(0));
        let stop = Arc::new(AtomicBool::new(false));
        let runtime = tokio::runtime::Handle::current();
        let (shared, closing) = (player.clone(), stop.clone());
        let reading = tokio::task::spawn_blocking(move || {
            let data: Vec<u8> = (0..100u8).collect();
            let mut stream = BlockingStream::new(runtime, Cursor::new(data), shared, 10, closing);
            let mut first = [0u8; 20];
            stream.read_exact(&mut first).unwrap();
            stream.seek(SeekFrom::Start(5)).unwrap();
            let mut again = [0u8; 2];
            stream.read_exact(&mut again).unwrap();
            assert_eq!(again, [5, 6]);
            stream.seek(SeekFrom::Start(30)).unwrap();
            let mut later = [0u8; 4];
            stream.read(&mut later)
        });
        tokio::time::sleep(std::time::Duration::from_millis(500)).await;
        assert!(!reading.is_finished());
        player.store(25, Ordering::SeqCst);
        assert_eq!(reading.await.unwrap().unwrap(), 4);
        let runtime = tokio::runtime::Handle::current();
        let closed = tokio::task::spawn_blocking(move || {
            stop.store(true, Ordering::SeqCst);
            let mut stream = BlockingStream::new(
                runtime,
                Cursor::new(vec![1u8; 4]),
                Arc::new(AtomicU64::new(0)),
                10,
                stop,
            );
            stream.read(&mut [0u8; 2])
        });
        assert!(closed.await.unwrap().is_err());
    }

    #[tokio::test(flavor = "multi_thread", worker_threads = 2)]
    async fn a_read_waiting_for_missing_data_ends_when_closed() {
        let (_writer, waiting) = tokio::io::duplex(64);
        let stop = Arc::new(AtomicBool::new(false));
        let runtime = tokio::runtime::Handle::current();
        let closing = stop.clone();
        let reading = tokio::task::spawn_blocking(move || {
            let player = Arc::new(AtomicU64::new(0));
            let mut stream = BlockingStream::new(runtime, waiting, player, 1 << 20, closing);
            stream.read(&mut [0u8; 8])
        });
        tokio::time::sleep(std::time::Duration::from_millis(100)).await;
        stop.store(true, Ordering::SeqCst);
        let finished = tokio::time::timeout(std::time::Duration::from_secs(3), reading).await;
        assert!(finished.expect("the read ends").unwrap().is_err());
    }
}
