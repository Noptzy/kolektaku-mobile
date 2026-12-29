use domain::error::SourceError;
use domain::film::FilmTarget;
use domain::stream::EmbedPlayback;

use super::BoxFuture;

pub trait FilmPlayer: Send + Sync {
    fn open(&self, target: FilmTarget) -> BoxFuture<'_, Result<EmbedPlayback, SourceError>>;
}
