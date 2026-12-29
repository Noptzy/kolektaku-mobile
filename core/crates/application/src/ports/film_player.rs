use domain::error::SourceError;
use domain::film::{FilmPlayback, FilmTarget};

use super::BoxFuture;

pub trait FilmPlayer: Send + Sync {
    fn open(&self, target: FilmTarget) -> BoxFuture<'_, Result<FilmPlayback, SourceError>>;
}
