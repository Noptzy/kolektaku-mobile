use domain::error::SourceError;
use domain::film::FilmTarget;
use domain::stream::{EmbedPlayback, SubtitleTrack};

use super::BoxFuture;

pub trait FilmPlayer: Send + Sync {
    fn open(&self, target: FilmTarget) -> BoxFuture<'_, Result<EmbedPlayback, SourceError>>;

    fn subtitles(&self, _target: FilmTarget) -> BoxFuture<'_, Vec<SubtitleTrack>> {
        Box::pin(async { Vec::new() })
    }
}
