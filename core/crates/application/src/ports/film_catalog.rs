use domain::error::SourceError;
use domain::film::{
    FilmDetail, FilmEpisode, FilmKind, FilmMakerKind, FilmPage, FilmProfile, FilmRef, FilmShelf,
};

use super::BoxFuture;

pub trait FilmCatalog: Send + Sync {
    fn shelf(
        &self,
        kind: FilmKind,
        shelf: FilmShelf,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>>;

    fn search(
        &self,
        kind: FilmKind,
        query: String,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>>;

    fn film(&self, reference: FilmRef) -> BoxFuture<'_, Result<FilmDetail, SourceError>>;

    fn episodes(
        &self,
        series: u64,
        season: u32,
    ) -> BoxFuture<'_, Result<Vec<FilmEpisode>, SourceError>>;

    fn maker(
        &self,
        kind: FilmMakerKind,
        id: u64,
    ) -> BoxFuture<'_, Result<FilmProfile, SourceError>>;
}
