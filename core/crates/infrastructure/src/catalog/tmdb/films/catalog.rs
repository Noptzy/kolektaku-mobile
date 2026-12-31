use application::ports::{BoxFuture, FilmCatalog};
use domain::error::SourceError;
use domain::film::{
    FilmDetail, FilmEpisode, FilmKind, FilmMakerKind, FilmPage, FilmProfile, FilmRef, FilmShelf,
};

use super::detail::{RawDetail, map_detail};
use super::facts::RawFacts;
use super::listing::{RawPage, map_page};
use super::people_names::name_crew;
use super::url::{film_search_url, film_url, shelf_url};
use crate::catalog::day::since_epoch;
use crate::catalog::tmdb::TmdbClient;
use crate::catalog::tmdb::title::written;
use crate::catalog::tmdb::url::{ENGLISH, INDONESIAN};

impl TmdbClient {
    async fn film_page(&self, url: String, kind: FilmKind) -> Result<FilmPage, SourceError> {
        Ok(map_page(self.named_page(url).await?, kind))
    }

    pub(super) async fn named_page(&self, url: String) -> Result<RawPage, SourceError> {
        let english = url.replace(INDONESIAN, ENGLISH);
        let page: RawPage = self.read(url).await?;
        let names: Option<RawPage> = match page.lacks_names() {
            true => self.read(english).await.ok(),
            false => None,
        };
        Ok(page.named_like(names.as_ref()))
    }

    async fn film_in(
        &self,
        reference: FilmRef,
        language: &str,
    ) -> Result<(RawDetail, RawFacts), SourceError> {
        let raw: serde_json::Value = self
            .read(film_url(self.base(), reference, language))
            .await?;
        let changed = |error: serde_json::Error| SourceError::MarkupChanged(error.to_string());
        let facts = serde_json::from_value(raw.clone()).map_err(changed)?;
        Ok((serde_json::from_value(raw).map_err(changed)?, facts))
    }

    async fn whole_film(&self, reference: FilmRef) -> Result<FilmDetail, SourceError> {
        let (mut film, mut facts) = self.film_in(reference, INDONESIAN).await?;
        film.overview = written(film.overview);
        let english = match film.lacks_names() || film.overview.is_none() {
            true => self.film_in(reference, ENGLISH).await.ok(),
            false => None,
        };
        if let Some((_, others)) = &english {
            name_crew(&mut facts.created_by, &others.created_by);
        }
        let english = english.map(|(detail, _)| detail);
        let story = english.as_ref().and_then(|other| other.overview.clone());
        film.overview = film.overview.or(story);
        map_detail(film.named_like(english.as_ref()), facts, reference)
            .ok_or_else(|| SourceError::MarkupChanged("film tanpa judul".into()))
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

    fn maker(
        &self,
        kind: FilmMakerKind,
        id: u64,
    ) -> BoxFuture<'_, Result<FilmProfile, SourceError>> {
        Box::pin(self.film_maker(kind, id))
    }
}
