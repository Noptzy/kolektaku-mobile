use domain::error::SourceError;

use super::BoxFuture;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentRequest {
    pub info_hash: String,
    pub trackers: Vec<String>,
    pub file_path: Option<String>,
    pub episode: u32,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentPlayback {
    pub url: String,
    pub file_name: String,
    pub size_bytes: u64,
}

#[derive(Debug, Clone, Copy, Default, PartialEq, Eq)]
pub struct TorrentStatus {
    pub peers: u32,
    pub bytes_per_sec: u64,
    pub downloaded_bytes: u64,
    pub uploaded_bytes: u64,
}

pub trait TorrentEngine: Send + Sync {
    fn start(&self, request: TorrentRequest)
    -> BoxFuture<'_, Result<TorrentPlayback, SourceError>>;

    fn status(&self) -> Option<TorrentStatus>;

    fn stop(&self) -> BoxFuture<'_, ()>;

    fn set_cache_limit(&self, bytes: u64);
}
