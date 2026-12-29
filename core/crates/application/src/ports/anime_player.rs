use domain::error::SourceError;
use domain::stream::{AnimeTarget, EmbedPlayback};

pub trait AnimePlayer: Send + Sync {
    fn open(&self, target: AnimeTarget) -> Result<EmbedPlayback, SourceError>;
}
