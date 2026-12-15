use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicBool, AtomicU64, Ordering};
use std::sync::{Arc, Mutex};
use std::time::Duration;

use application::ports::{
    BoxFuture, TorrentEngine, TorrentPlayback, TorrentRequest, TorrentStatus, TorrentSubtitle,
};
use domain::error::SourceError;
use librqbit::Session;

use super::cache_limit::{DEFAULT_CACHE_BYTES, trim_cache};
use super::engine_prepare::{Active, Current, Preparing, prepare};
use super::engine_steps::failed;
use super::session_options::session_options;
use super::subtitle_feed::Subtitles;

const STOP_WAIT: Duration = Duration::from_secs(2);
const MEGABIT_BYTES: f64 = 1_048_576.0;

pub struct RqbitEngine {
    folder: PathBuf,
    cache_bytes: AtomicU64,
    active: tokio::sync::Mutex<Option<Active>>,
    current: Current,
    subtitles: Subtitles,
    epoch: tokio::sync::watch::Sender<u64>,
}

impl RqbitEngine {
    pub fn new(folder: PathBuf) -> Self {
        Self {
            folder,
            cache_bytes: AtomicU64::new(DEFAULT_CACHE_BYTES),
            active: tokio::sync::Mutex::new(None),
            current: Arc::new(Mutex::new(None)),
            subtitles: Arc::default(),
            epoch: tokio::sync::watch::Sender::new(0),
        }
    }

    pub fn folder(&self) -> &Path {
        &self.folder
    }

    async fn session(&self) -> Result<Arc<Session>, SourceError> {
        Session::new_with_opts(self.folder.clone(), session_options())
            .await
            .map_err(failed)
    }

    async fn open(&self, request: TorrentRequest) -> Result<TorrentPlayback, SourceError> {
        self.close().await;
        let mut closing = self.epoch.subscribe();
        closing.borrow_and_update();
        let (folder, limit) = (self.folder.clone(), self.cache_bytes.load(Ordering::SeqCst));
        let _ = tokio::task::spawn_blocking(move || trim_cache(&folder, limit)).await;
        let session = self.session().await?;
        let stop = Arc::new(AtomicBool::new(false));
        let parts = Preparing {
            session: session.clone(),
            folder: &self.folder,
            current: &self.current,
            subtitles: self.subtitles.clone(),
            stop: stop.clone(),
        };
        let outcome = tokio::select! {
            outcome = prepare(parts, request) => outcome,
            _ = closing.changed() => Err(failed("closed while preparing")),
        };
        match outcome {
            Ok((playback, active)) if !closing.has_changed().unwrap_or(true) => {
                *self.active.lock().await = Some(active);
                Ok(playback)
            }
            outcome => {
                stop.store(true, Ordering::SeqCst);
                *self.current.lock().unwrap() = None;
                let _ = tokio::time::timeout(STOP_WAIT, session.stop()).await;
                Err(outcome
                    .err()
                    .unwrap_or_else(|| failed("closed while preparing")))
            }
        }
    }

    async fn close(&self) {
        self.epoch.send_modify(|epoch| *epoch += 1);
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
