use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use application::ports::{
    BoxFuture, TorrentEngine, TorrentPlayback, TorrentRequest, TorrentStatus,
};
use domain::error::SourceError;
use librqbit::{AddTorrent, AddTorrentOptions, ManagedTorrent, Session, SessionOptions};
use tokio::io::{AsyncReadExt, AsyncSeekExt};
use tokio::task::JoinHandle;

use super::cache_limit::{DEFAULT_CACHE_BYTES, trim_cache};
use super::engine_files::{files_of, mime_of, name_of};
use super::local_stream::{LocalStream, MediaReader, OpenMedia, Served};
use super::magnet::{choose_file, magnet};
use super::read_ahead::{Pace, READ_AHEAD_BYTES, pace};

const PREPARE_WAIT: Duration = Duration::from_secs(120);
const STOP_WAIT: Duration = Duration::from_secs(2);
const WATCH_EVERY: Duration = Duration::from_secs(2);
const START_BYTES: u64 = 4 * 1024 * 1024;
const END_BYTES: u64 = 2 * 1024 * 1024;
const MEGABIT_BYTES: f64 = 1_048_576.0;

struct Active {
    session: Arc<Session>,
    handle: Arc<ManagedTorrent>,
    stream: LocalStream,
    watcher: JoinHandle<()>,
}

pub struct RqbitEngine {
    folder: PathBuf,
    cache_bytes: AtomicU64,
    active: tokio::sync::Mutex<Option<Active>>,
    current: Arc<Mutex<Option<Arc<ManagedTorrent>>>>,
}

fn failed(detail: impl std::fmt::Display) -> SourceError {
    SourceError::Unavailable(format!("torrent: {detail}"))
}

async fn within<T>(
    wait: Duration,
    work: impl Future<Output = anyhow::Result<T>>,
) -> Result<T, SourceError> {
    tokio::time::timeout(wait, work)
        .await
        .map_err(|_| SourceError::Network("not enough peers answered in time".into()))?
        .map_err(failed)
}

async fn prebuffer(handle: &Arc<ManagedTorrent>, index: usize) -> anyhow::Result<()> {
    let mut stream = handle.clone().stream(index).await?;
    let len = stream.len();
    let mut start = vec![0u8; START_BYTES.min(len) as usize];
    stream.read_exact(&mut start).await?;
    let tail = END_BYTES.min(len);
    stream.seek(std::io::SeekFrom::Start(len - tail)).await?;
    let mut end = vec![0u8; tail as usize];
    stream.read_exact(&mut end).await?;
    Ok(())
}

fn opener(handle: &Arc<ManagedTorrent>, index: usize) -> OpenMedia {
    let handle = handle.clone();
    Arc::new(move || {
        let handle = handle.clone();
        Box::pin(async move {
            let stream = handle.stream(index).await.map_err(std::io::Error::other)?;
            Ok(Box::new(stream) as Box<dyn MediaReader>)
        })
    })
}

fn watch(
    session: Arc<Session>,
    handle: Arc<ManagedTorrent>,
    read_at: Arc<AtomicU64>,
) -> JoinHandle<()> {
    tokio::spawn(async move {
        let mut paused = false;
        loop {
            tokio::time::sleep(WATCH_EVERY).await;
            let downloaded = handle.stats().progress_bytes;
            match pace(
                downloaded,
                read_at.load(Ordering::SeqCst),
                paused,
                READ_AHEAD_BYTES,
            ) {
                Pace::Pause => paused = session.pause(&handle).await.is_ok(),
                Pace::Resume => paused = session.unpause(&handle).await.is_err(),
                Pace::Keep => {}
            }
        }
    })
}

impl RqbitEngine {
    pub fn new(folder: PathBuf) -> Self {
        Self {
            folder,
            cache_bytes: AtomicU64::new(DEFAULT_CACHE_BYTES),
            active: tokio::sync::Mutex::new(None),
            current: Arc::new(Mutex::new(None)),
        }
    }

    pub fn folder(&self) -> &Path {
        &self.folder
    }

    async fn session(&self) -> Result<Arc<Session>, SourceError> {
        let options = SessionOptions {
            listen: None,
            disable_upload: true,
            disable_local_service_discovery: true,
            persistence: None,
            fastresume: false,
            ..Default::default()
        };
        Session::new_with_opts(self.folder.clone(), options)
            .await
            .map_err(failed)
    }

    async fn open(&self, request: TorrentRequest) -> Result<TorrentPlayback, SourceError> {
        self.close().await;
        let (folder, limit) = (self.folder.clone(), self.cache_bytes.load(Ordering::SeqCst));
        let _ = tokio::task::spawn_blocking(move || trim_cache(&folder, limit)).await;
        let session = self.session().await?;
        let link = magnet(&request.info_hash, &request.trackers);
        let options = AddTorrentOptions {
            paused: true,
            overwrite: true,
            output_folder: Some(
                self.folder
                    .join(&request.info_hash)
                    .to_string_lossy()
                    .into_owned(),
            ),
            ..Default::default()
        };
        let added = within(
            PREPARE_WAIT,
            session.add_torrent(AddTorrent::from_url(link), Some(options)),
        )
        .await?;
        let handle = added
            .into_handle()
            .ok_or_else(|| failed("the torrent was not added"))?;
        let files = handle.with_metadata(files_of).map_err(failed)?;
        let index = choose_file(&files, request.file_path.as_deref(), request.episode)
            .ok_or_else(|| SourceError::NotFound("no video file for this episode".into()))?;
        within(PREPARE_WAIT, handle.wait_until_initialized()).await?;
        within(
            PREPARE_WAIT,
            session.update_only_files(&handle, &HashSet::from([index])),
        )
        .await?;
        within(PREPARE_WAIT, session.unpause(&handle)).await?;
        within(PREPARE_WAIT, prebuffer(&handle, index)).await?;
        let name = name_of(&files[index].path);
        let served = Served {
            open: opener(&handle, index),
            len: files[index].size_bytes,
            mime: mime_of(&name),
            read_at: Arc::new(AtomicU64::new(0)),
        };
        let read_at = served.read_at.clone();
        let stream = LocalStream::serve(served, &name).await.map_err(failed)?;
        let playback = TorrentPlayback {
            url: stream.url(),
            file_name: name,
            size_bytes: files[index].size_bytes,
        };
        let watcher = watch(session.clone(), handle.clone(), read_at);
        *self.current.lock().unwrap() = Some(handle.clone());
        *self.active.lock().await = Some(Active {
            session,
            handle,
            stream,
            watcher,
        });
        Ok(playback)
    }

    async fn close(&self) {
        *self.current.lock().unwrap() = None;
        let Some(active) = self.active.lock().await.take() else {
            return;
        };
        active.watcher.abort();
        active.stream.close();
        let id = active.handle.id();
        let session = active.session.clone();
        let _ = tokio::time::timeout(STOP_WAIT, async move {
            let _ = session.delete(id.into(), false).await;
            session.stop().await;
        })
        .await;
    }
}

impl TorrentEngine for RqbitEngine {
    fn start(
        &self,
        request: TorrentRequest,
    ) -> BoxFuture<'_, Result<TorrentPlayback, SourceError>> {
        Box::pin(self.open(request))
    }

    fn status(&self) -> Option<TorrentStatus> {
        let handle = self.current.lock().unwrap().clone()?;
        let stats = handle.stats();
        let live = stats.live.as_ref();
        Some(TorrentStatus {
            peers: live.map_or(0, |live| live.snapshot.peer_stats.live),
            bytes_per_sec: live.map_or(0, |live| (live.download_speed.mbps * MEGABIT_BYTES) as u64),
            downloaded_bytes: stats.progress_bytes,
            uploaded_bytes: stats.uploaded_bytes,
        })
    }

    fn stop(&self) -> BoxFuture<'_, ()> {
        Box::pin(self.close())
    }

    fn set_cache_limit(&self, bytes: u64) {
        self.cache_bytes.store(bytes, Ordering::SeqCst);
    }
}
