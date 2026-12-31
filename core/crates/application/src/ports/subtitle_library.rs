use domain::film::FilmSpot;
use domain::stream::SubtitleTrack;

use super::BoxFuture;

pub trait SubtitleLibrary: Send + Sync {
    fn versions<'a>(
        &'a self,
        title_id: &'a str,
        spot: Option<FilmSpot>,
    ) -> BoxFuture<'a, Vec<SubtitleTrack>>;
}
