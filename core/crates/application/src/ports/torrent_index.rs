use domain::error::SourceError;
use domain::torrent::TorrentRelease;

use super::BoxFuture;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentQuery {
    pub catalog_id: Option<u64>,
    pub titles: Vec<String>,
    pub episode: u32,
}

pub trait TorrentIndex: Send + Sync {
    fn id(&self) -> &str;

    fn releases(
        &self,
        query: TorrentQuery,
    ) -> BoxFuture<'_, Result<Vec<TorrentRelease>, SourceError>>;
}
