use std::num::NonZeroU32;
use std::sync::Arc;
use std::sync::atomic::{AtomicU64, Ordering};
use std::time::Duration;

use domain::error::SourceError;
use librqbit::{ManagedTorrent, Session};
use tokio::io::{AsyncReadExt, AsyncSeekExt};
use tokio::task::JoinHandle;

use super::local_stream::{MediaReader, OpenMedia};
use super::read_ahead::{Pace, READ_AHEAD_BYTES, pace};

pub const PREPARE_WAIT: Duration = Duration::from_secs(120);
const WATCH_EVERY: Duration = Duration::from_secs(1);
const TRICKLE_BPS: u32 = 32 * 1024;
const START_BYTES: u64 = 4 * 1024 * 1024;
const END_BYTES: u64 = 2 * 1024 * 1024;

pub fn failed(detail: impl std::fmt::Display) -> SourceError {
    SourceError::Unavailable(format!("torrent: {detail}"))
}

pub async fn within<T>(
    wait: Duration,
    work: impl Future<Output = anyhow::Result<T>>,
) -> Result<T, SourceError> {
    tokio::time::timeout(wait, work)
        .await
        .map_err(|_| SourceError::Network("not enough peers answered in time".into()))?
        .map_err(failed)
}

pub async fn prebuffer(handle: &Arc<ManagedTorrent>, index: usize) -> anyhow::Result<()> {
    let head = async {
        let mut stream = handle.clone().stream(index).await?;
        let mut start = vec![0u8; START_BYTES.min(stream.len()) as usize];
        stream.read_exact(&mut start).await?;
        anyhow::Ok(())
    };
    let tail = async {
        let mut stream = handle.clone().stream(index).await?;
        let len = stream.len();
        let tail = END_BYTES.min(len);
        stream.seek(std::io::SeekFrom::Start(len - tail)).await?;
        let mut end = vec![0u8; tail as usize];
        stream.read_exact(&mut end).await?;
        anyhow::Ok(())
    };
    tokio::try_join!(head, tail)?;
    Ok(())
}

pub fn opener(handle: &Arc<ManagedTorrent>, index: usize) -> OpenMedia {
    let handle = handle.clone();
    Arc::new(move || {
        let handle = handle.clone();
        Box::pin(async move {
            let stream = handle.stream(index).await.map_err(std::io::Error::other)?;
            Ok(Box::new(stream) as Box<dyn MediaReader>)
        })
    })
}

pub fn watch(
    session: Arc<Session>,
    handle: Arc<ManagedTorrent>,
    read_at: Arc<AtomicU64>,
) -> JoinHandle<()> {
    tokio::spawn(async move {
        let mut slowed = false;
        loop {
            tokio::time::sleep(WATCH_EVERY).await;
            let downloaded = handle.stats().progress_bytes;
            let player = read_at.load(Ordering::SeqCst);
            match pace(downloaded, player, slowed, READ_AHEAD_BYTES) {
                Pace::Pause => {
                    session
                        .ratelimits
                        .set_download_bps(NonZeroU32::new(TRICKLE_BPS));
                    slowed = true;
                }
                Pace::Resume => {
                    session.ratelimits.set_download_bps(None);
                    slowed = false;
                }
                Pace::Keep => {}
            }
        }
    })
}
