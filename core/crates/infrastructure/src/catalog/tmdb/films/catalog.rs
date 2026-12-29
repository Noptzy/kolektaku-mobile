use application::ports::{BoxFuture, FilmCatalog};
use domain::error::SourceError;
use domain::film::{FilmDetail, FilmEpisode, FilmKind, FilmPage, FilmRef, FilmShelf};

use super::detail::{RawDetail, map_detail};
use super::listing::{RawPage, map_page};
use super::url::{film_search_url, film_url, shelf_url};
use crate::catalog::tmdb::TmdbClient;
use crate::catalog::tmdb::url::{ENGLISH, INDONESIAN};

const UNIX_EPOCH_DAY: i64 = 719_468;

impl TmdbClient {
    async fn film_page(&self, url: String, kind: FilmKind) -> Result<FilmPage, SourceError> {
        Ok(map_page(self.read::<RawPage>(url).await?, kind))
    }

    async fn film_in(&self, reference: FilmRef, language: &str) -> Result<FilmDetail, SourceError> {
        let raw: RawDetail = self
            .read(film_url(self.base(), reference, language))
            .await?;
        map_detail(raw, reference)
            .ok_or_else(|| SourceError::MarkupChanged("film tanpa judul".into()))
    }

    async fn whole_film(&self, reference: FilmRef) -> Result<FilmDetail, SourceError> {
        let mut film = self.film_in(reference, INDONESIAN).await?;
        if film.overview.is_empty()
            && let Ok(english) = self.film_in(reference, ENGLISH).await
        {
            film.overview = english.overview;
        }
        Ok(film)
    }

    async fn film_episodes(
        &self,
        series: u64,
        season: u32,
    ) -> Result<Vec<FilmEpisode>, SourceError> {
        let season = self.season(series, season).await?;
        Ok(season
            .episodes
            .into_iter()
            .map(|episode| FilmEpisode {
                number: episode.number,
                title: episode.title,
                thumbnail_url: episode.still_url,
                air_day: episode.day.map(|day| day - UNIX_EPOCH_DAY),
            })
            .collect())
    }
}

impl FilmCatalog for TmdbClient {
    fn shelf(
        &self,
        kind: FilmKind,
        shelf: FilmShelf,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>> {
        let url = shelf_url(self.base(), kind, shelf, page);
        Box::pin(self.film_page(url, kind))
    }

    fn search(
        &self,
        kind: FilmKind,
        query: String,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>> {
        let url = film_search_url(self.base(), kind, &query, page);
        Box::pin(self.film_page(url, kind))
    }

    fn film(&self, reference: FilmRef) -> BoxFuture<'_, Result<FilmDetail, SourceError>> {
        Box::pin(self.whole_film(reference))
    }

    fn episodes(
        &self,
        series: u64,
        season: u32,
    ) -> BoxFuture<'_, Result<Vec<FilmEpisode>, SourceError>> {
        Box::pin(self.film_episodes(series, season))
    }
}
