use std::collections::HashSet;
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use application::ports::{
    BoxFuture, TorrentEngine, TorrentPlayback, TorrentRequest, TorrentStatus, TorrentSubtitle,
};
use domain::error::SourceError;
use librqbit::{AddTorrent, AddTorrentOptions, ManagedTorrent, Session, SessionOptions};
use tokio::task::JoinHandle;

use super::cache_limit::{DEFAULT_CACHE_BYTES, trim_cache};
use super::engine_files::{files_of, mime_of, name_of};
use super::engine_steps::{PREPARE_WAIT, failed, opener, prebuffer, watch, within};
use super::local_stream::{LocalStream, Served};
use super::magnet::{choose_file, magnet};
use super::subtitle_feed::{Subtitles, follow};

const STOP_WAIT: Duration = Duration::from_secs(2);
const MEGABIT_BYTES: f64 = 1_048_576.0;

struct Active {
    session: Arc<Session>,
    handle: Arc<ManagedTorrent>,
    stream: LocalStream,
    watcher: JoinHandle<()>,
    stop: Arc<AtomicBool>,
}

pub struct RqbitEngine {
    folder: PathBuf,
    cache_bytes: AtomicU64,
    active: tokio::sync::Mutex<Option<Active>>,
    current: Arc<Mutex<Option<Arc<ManagedTorrent>>>>,
    subtitles: Subtitles,
}

impl RqbitEngine {
    pub fn new(folder: PathBuf) -> Self {
        Self {
            folder,
            cache_bytes: AtomicU64::new(DEFAULT_CACHE_BYTES),
            active: tokio::sync::Mutex::new(None),
            current: Arc::new(Mutex::new(None)),
            subtitles: Arc::default(),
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
        let stop = Arc::new(AtomicBool::new(false));
        let tracks = if name.to_lowercase().ends_with(".mkv") {
            let store = self.subtitles.clone();
            follow(&handle, index, read_at.clone(), stop.clone(), store).await
        } else {
            Vec::new()
        };
        let playback = TorrentPlayback {
            url: stream.url(),
            file_name: name,
            size_bytes: files[index].size_bytes,
            tracks,
        };
        let watcher = watch(session.clone(), handle.clone(), read_at);
        *self.current.lock().unwrap() = Some(handle.clone());
        *self.active.lock().await = Some(Active {
            session,
            handle,
            stream,
            watcher,
            stop,
        });
        Ok(playback)
    }

    async fn close(&self) {
        *self.current.lock().unwrap() = None;
        let Some(active) = self.active.lock().await.take() else {
            return;
        };
        active.stop.store(true, Ordering::SeqCst);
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

    fn subtitles(&self) -> Vec<TorrentSubtitle> {
        self.subtitles.lock().unwrap().clone()
    }

    fn stop(&self) -> BoxFuture<'_, ()> {
        Box::pin(self.close())
    }

    fn set_cache_limit(&self, bytes: u64) {
        self.cache_bytes.store(bytes, Ordering::SeqCst);
    }
}
