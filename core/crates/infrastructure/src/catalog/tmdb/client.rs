use std::sync::Arc;

use domain::error::SourceError;
use serde::de::DeserializeOwned;
use serde_json::Value;

use super::model::{TmdbFound, TmdbRef, TmdbSeason, TmdbTitle};
use super::schema::{RawFound, RawSeason, RawTitle};
use super::search::{RawSearch, only_match};
use super::season::{map_season, with_titles_from};
use super::title::map_title;
use super::url::{
    ENGLISH, INDONESIAN, find_by_imdb_url, find_by_tvdb_url, key_check_url, search_url, season_url,
    title_url,
};
use crate::catalog::answer::{missing_key, read_answer, switched_off};
use crate::catalog::title_links::TitleHint;
use crate::config::{CatalogKeys, CatalogService, SourceSettings};
use crate::http::{HttpClient, HttpRequest};

const SERVICE: CatalogService = CatalogService::Tmdb;

pub struct TmdbClient {
    http: Arc<dyn HttpClient>,
    keys: Arc<CatalogKeys>,
    settings: SourceSettings,
}

impl TmdbClient {
    pub fn new(
        http: Arc<dyn HttpClient>,
        keys: Arc<CatalogKeys>,
        settings: SourceSettings,
    ) -> Self {
        Self {
            http,
            keys,
            settings,
        }
    }

    pub(super) fn base(&self) -> &str {
        self.settings.base_url.trim_end_matches('/')
    }

    pub fn is_on(&self) -> bool {
        self.settings.enabled && self.keys.is_set(SERVICE)
    }

    async fn ask<T: DeserializeOwned>(&self, url: String, key: &str) -> Result<T, SourceError> {
        let request = HttpRequest::get(url)
            .with_header("accept", "application/json")
            .with_header("authorization", &format!("Bearer {key}"));
        read_answer(SERVICE, &self.http.send(request).await?)
    }

    pub(super) async fn read<T: DeserializeOwned>(&self, url: String) -> Result<T, SourceError> {
        if !self.settings.enabled {
            return Err(switched_off(SERVICE));
        }
        let key = self.keys.get(SERVICE).ok_or_else(|| missing_key(SERVICE))?;
        self.ask(url, &key).await
    }

    pub async fn check_key(&self, key: &str) -> Result<(), SourceError> {
        let _: Value = self.ask(key_check_url(self.base()), key).await?;
        Ok(())
    }

    pub async fn title(&self, target: TmdbRef) -> Result<TmdbTitle, SourceError> {
        let raw: RawTitle = self.read(title_url(self.base(), target)).await?;
        Ok(map_title(raw))
    }

    pub async fn season(&self, show: u64, season: u32) -> Result<TmdbSeason, SourceError> {
        let address = |language| season_url(self.base(), show, season, language);
        let (indonesian, english) = tokio::try_join!(
            self.read::<RawSeason>(address(INDONESIAN)),
            self.read::<RawSeason>(address(ENGLISH)),
        )?;
        Ok(with_titles_from(
            map_season(indonesian),
            map_season(english),
        ))
    }

    pub async fn search(&self, hint: &TitleHint) -> Result<Option<TmdbRef>, SourceError> {
        let address = search_url(self.base(), hint.movie, &hint.query, hint.year);
        let raw: RawSearch = self.read(address).await?;
        Ok(only_match(raw, hint))
    }

    async fn find(&self, url: String) -> Result<TmdbFound, SourceError> {
        let raw: RawFound = self.read(url).await?;
        Ok(TmdbFound {
            movies: raw.movie_results.into_iter().map(|hit| hit.id).collect(),
            shows: raw.tv_results.into_iter().map(|hit| hit.id).collect(),
        })
    }

    pub async fn find_by_tvdb(&self, tvdb: u64) -> Result<TmdbFound, SourceError> {
        self.find(find_by_tvdb_url(self.base(), tvdb)).await
    }

    pub async fn find_by_imdb(&self, imdb: &str) -> Result<TmdbFound, SourceError> {
        self.find(find_by_imdb_url(self.base(), imdb)).await
    }
}
