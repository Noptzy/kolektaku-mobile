use application::ports::{BoxFuture, FilmCatalog};
use domain::error::SourceError;
use domain::film::{FilmDetail, FilmEpisode, FilmKind, FilmPage, FilmRef, FilmShelf};

use super::detail::map_detail;
use super::listing::{RawPage, map_page};
use super::readable::{is_readable, use_readable_titles};
use super::url::{film_search_url, film_url, shelf_url};
use crate::catalog::day::since_epoch;
use crate::catalog::tmdb::TmdbClient;
use crate::catalog::tmdb::url::{ENGLISH, INDONESIAN};

impl TmdbClient {
    async fn film_page(&self, url: String, kind: FilmKind) -> Result<FilmPage, SourceError> {
        let english = url.replace(INDONESIAN, ENGLISH);
        let mut page = map_page(self.read::<RawPage>(url).await?, kind);
        if page.cards.iter().any(|card| !is_readable(&card.title))
            && let Ok(raw) = self.read::<RawPage>(english).await
        {
            use_readable_titles(&mut page.cards, &map_page(raw, kind).cards);
        }
        Ok(page)
    }

    async fn film_in(&self, reference: FilmRef, language: &str) -> Result<FilmDetail, SourceError> {
        let raw: serde_json::Value = self
            .read(film_url(self.base(), reference, language))
            .await?;
        let changed = |error: serde_json::Error| SourceError::MarkupChanged(error.to_string());
        let facts = serde_json::from_value(raw.clone()).map_err(changed)?;
        let detail = serde_json::from_value(raw).map_err(changed)?;
        map_detail(detail, facts, reference)
            .ok_or_else(|| SourceError::MarkupChanged("film tanpa judul".into()))
    }

    async fn whole_film(&self, reference: FilmRef) -> Result<FilmDetail, SourceError> {
        let mut film = self.film_in(reference, INDONESIAN).await?;
        let foreign = !is_readable(&film.card.title);
        let unreadable = film.related.iter().any(|card| !is_readable(&card.title));
        if (foreign || unreadable || film.overview.is_empty())
            && let Ok(english) = self.film_in(reference, ENGLISH).await
        {
            if film.overview.is_empty() {
                film.overview = english.overview;
            }
            if foreign {
                film.card.title = english.card.title;
            }
            use_readable_titles(&mut film.related, &english.related);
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
                air_day: episode.day.map(since_epoch),
                overview: episode.overview,
                minutes: episode.minutes,
                score: episode.score,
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
