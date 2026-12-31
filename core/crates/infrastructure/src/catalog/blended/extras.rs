use std::sync::Arc;

use domain::error::SourceError;
use tokio::sync::Mutex;
use tokio::task::JoinSet;

use super::story::{Story, movie_story, own_airings, show_story};
use crate::catalog::anizip::fetch_mappings;
use crate::catalog::mal_api::{MalAnime, MalClient};
use crate::catalog::memory::CatalogMemory;
use crate::catalog::title_links::{
    Airing, TitleHint, TitleMapping, parse_mapping, resolve_tmdb, seasons_on_air,
};
use crate::catalog::tmdb::{TmdbClient, TmdbRef, TmdbSeason, TmdbTitle};
use crate::http::HttpClient;

pub(super) const HOUR_SECS: u64 = 60 * 60;
pub(super) const DAY_SECS: u64 = 24 * HOUR_SECS;
const LANES: usize = 16;

pub struct CatalogExtras {
    pub(super) tmdb: Arc<TmdbClient>,
    mal: Arc<MalClient>,
    pub(super) pages: Arc<dyn HttpClient>,
    pub(super) memory: CatalogMemory,
    lanes: [Mutex<()>; LANES],
}

fn link_ttl(link: &Option<TmdbRef>) -> u64 {
    link.map_or(DAY_SECS, |_| 30 * DAY_SECS)
}

async fn recall_season(
    tmdb: Arc<TmdbClient>,
    memory: CatalogMemory,
    show: u64,
    number: u32,
) -> Result<TmdbSeason, SourceError> {
    let key = format!("tmdb-season:named:{show}:{number}");
    let fetch = tmdb.season(show, number);
    memory.recall(&key, |_| 6 * HOUR_SECS, fetch).await
}

impl CatalogExtras {
    pub fn new(
        tmdb: Arc<TmdbClient>,
        mal: Arc<MalClient>,
        pages: Arc<dyn HttpClient>,
        memory: CatalogMemory,
    ) -> Self {
        Self {
            tmdb,
            mal,
            pages,
            memory,
            lanes: std::array::from_fn(|_| Mutex::new(())),
        }
    }

    pub fn tells_stories(&self) -> bool {
        self.tmdb.is_on()
    }

    pub fn knows_anime(&self) -> bool {
        self.mal.is_on()
    }

    pub(super) async fn mapping(&self, id: u64) -> Result<TitleMapping, SourceError> {
        let fetch = async {
            let body = fetch_mappings(self.pages.as_ref(), id).await?;
            parse_mapping(&body)
                .ok_or_else(|| SourceError::MarkupChanged("pemetaan judul berubah".into()))
        };
        let key = format!("mapping:{id}");
        self.memory.recall(&key, |_| 6 * HOUR_SECS, fetch).await
    }

    pub(super) async fn link(
        &self,
        id: u64,
        map: &TitleMapping,
    ) -> Result<Option<TmdbRef>, SourceError> {
        let key = format!("tmdb-link:{id}");
        let fetch = resolve_tmdb(&self.tmdb, map);
        self.memory.recall(&key, link_ttl, fetch).await
    }

    async fn title(&self, target: TmdbRef) -> Result<TmdbTitle, SourceError> {
        let key = format!("tmdb-title:{target:?}");
        let fetch = self.tmdb.title(target);
        self.memory.recall(&key, |_| DAY_SECS, fetch).await
    }

    async fn seasons(&self, show: u64, title: &TmdbTitle, airings: &[Airing]) -> Vec<TmdbSeason> {
        let mut asked = JoinSet::new();
        for number in seasons_on_air(&title.seasons, airings) {
            let (tmdb, memory) = (self.tmdb.clone(), self.memory.clone());
            asked.spawn(recall_season(tmdb, memory, show, number));
        }
        let answers = asked.join_all().await;
        answers.into_iter().filter_map(Result::ok).collect()
    }

    pub(super) async fn searched(&self, id: u64, hint: Option<&TitleHint>) -> Option<TmdbRef> {
        let key = format!("tmdb-search:{id}");
        let Some(hint) = hint else {
            return self.memory.remembered(&key).await?;
        };
        let fetch = self.tmdb.search(hint);
        self.memory.recall(&key, link_ttl, fetch).await.ok()?
    }

    pub async fn story(
        &self,
        id: u64,
        hint: Option<&TitleHint>,
    ) -> Result<Option<Story>, SourceError> {
        let _turn = self.lanes[id as usize % LANES].lock().await;
        let mapping = match self.mapping(id).await {
            Ok(mapping) => match self.link(id, &mapping).await? {
                Some(target) => return self.mapped_story(target, &mapping).await,
                None => Ok(None),
            },
            Err(error) => Err(error),
        };
        match self.searched(id, hint).await {
            Some(target) => self.searched_story(target).await,
            None => mapping,
        }
    }

    async fn searched_story(&self, target: TmdbRef) -> Result<Option<Story>, SourceError> {
        let title = self.title(target).await?;
        let TmdbRef::Show(show) = target else {
            return Ok(Some(movie_story(title)));
        };
        let Some(first) = title.seasons.first().copied() else {
            return Ok(None);
        };
        let season = self.season(show, first.number).await?;
        let airings = own_airings(&season);
        Ok(show_story(title, &[season], &airings))
    }

    async fn season(&self, show: u64, number: u32) -> Result<TmdbSeason, SourceError> {
        recall_season(self.tmdb.clone(), self.memory.clone(), show, number).await
    }

    async fn mapped_story(
        &self,
        target: TmdbRef,
        mapping: &TitleMapping,
    ) -> Result<Option<Story>, SourceError> {
        let title = self.title(target).await?;
        let TmdbRef::Show(show) = target else {
            return Ok(Some(movie_story(title)));
        };
        let seasons = self.seasons(show, &title, &mapping.airings).await;
        Ok(show_story(title, &seasons, &mapping.airings))
    }

    pub async fn anime(&self, mal_id: u64) -> Result<MalAnime, SourceError> {
        let key = format!("mal:{mal_id}");
        let fetch = self.mal.anime(mal_id);
        self.memory.recall(&key, |_| DAY_SECS, fetch).await
    }

    pub async fn anime_of(&self, id: u64) -> Result<Option<MalAnime>, SourceError> {
        match self.mapping(id).await?.mal {
            Some(mal_id) => self.anime(mal_id).await.map(Some),
            None => Ok(None),
        }
    }
}
