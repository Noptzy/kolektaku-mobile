use std::sync::Arc;

use application::ports::{Clock, MetadataCatalog};
use domain::error::SourceError;
use domain::media::{
    Discover, EpisodeInfo, MediaDetail, MediaFormat, MediaId, MediaKind, MediaListKind, MediaPage,
    MediaSummary, Profile, ProfileKind, ProfileSummary,
};
use serde_json::{Value, json};

use super::catalog_support::{fetch_page, keep_all};
pub(super) use super::catalog_support::{media_type, parse};
use super::covers::fetch_covers;
use super::discover::discover_variables;
use super::format_lookup::fetch_comic_formats;
use super::graphql::GraphQl;
use super::grouped_lists::fetch_grouped;
use super::list_request::list_request;
use super::mapper::map_detail;
use super::matching::match_all;
use super::profile_fetch::{fetch_people, fetch_profile};
use super::queries::{detail_query, discover_query, list_query, search_query};
use super::schema::{RawDetailResponse, RawSummary};
use super::search_request::search_variables;
use super::season_chain::fetch_season_chain;
use super::title_cache::match_remembered;
use crate::catalog::anizip::{merge_pictures, pictured_episodes};
use crate::catalog::mal::titled_episodes;
use crate::http::{HttpClient, ResponseCache};

const ENDPOINT: &str = "https://graphql.anilist.co";
const PAGE_SIZE: u32 = 20;
const ANIME_COUNTRY: &str = "JP";

pub struct AniListCatalog {
    pub(super) graphql: GraphQl,
    pages: Arc<dyn HttpClient>,
    clock: Arc<dyn Clock>,
    titles: Option<Arc<ResponseCache>>,
}

impl AniListCatalog {
    pub fn new(http: Arc<dyn HttpClient>, clock: Arc<dyn Clock>) -> Self {
        Self {
            graphql: GraphQl::new(http.clone(), ENDPOINT),
            pages: http,
            clock,
            titles: None,
        }
    }

    pub fn with_page_client(mut self, pages: Arc<dyn HttpClient>) -> Self {
        self.pages = pages;
        self
    }

    pub fn with_title_cache(mut self, titles: Arc<ResponseCache>) -> Self {
        self.titles = Some(titles);
        self
    }

    async fn page(
        &self,
        query: String,
        variables: Value,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        fetch_page(&self.graphql, query, variables, page, keep_all).await
    }
}

impl MetadataCatalog for AniListCatalog {
    async fn detail(&self, kind: MediaKind, id: MediaId) -> Result<MediaDetail, SourceError> {
        let mut detail = self.detail_fast(kind, id).await?;
        detail.episodes = self.episode_titles(&detail).await;
        Ok(detail)
    }

    async fn detail_fast(&self, kind: MediaKind, id: MediaId) -> Result<MediaDetail, SourceError> {
        let variables = json!({ "id": id.get(), "type": media_type(kind) });
        let data = self.graphql.run(&detail_query(), variables).await?;
        let response: RawDetailResponse = parse(data, "detail")?;
        if response.media.summary.is_adult == Some(true) {
            return Err(SourceError::NotFound(id.get().to_string()));
        }
        Ok(map_detail(response.media))
    }

    async fn episode_titles(&self, detail: &MediaDetail) -> Vec<EpisodeInfo> {
        if detail.summary.kind != MediaKind::Anime {
            return detail.episodes.clone();
        }
        let (titled, pictured) = tokio::join!(
            titled_episodes(self.pages.as_ref(), detail),
            pictured_episodes(self.pages.as_ref(), detail.summary.id.get()),
        );
        merge_pictures(titled, pictured)
    }

    async fn list(
        &self,
        kind: MediaKind,
        list: MediaListKind,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        if list == MediaListKind::Seasonal && kind != MediaKind::Anime {
            return Err(SourceError::Unsupported(
                "seasonal lists exist for anime only".into(),
            ));
        }
        let request = list_request(kind, list, page, self.clock.now_secs(), media_type(kind));
        let query = list_query(request.rich, request.prequels);
        if request.prequels {
            let keep = RawSummary::has_prequel;
            return fetch_page(&self.graphql, query, request.variables, page, keep).await;
        }
        self.page(query, request.variables, page).await
    }

    async fn lists(
        &self,
        kind: MediaKind,
        lists: &[MediaListKind],
    ) -> Result<Vec<MediaPage>, SourceError> {
        fetch_grouped(&self.graphql, kind, lists, self.clock.now_secs()).await
    }

    async fn search(
        &self,
        kind: MediaKind,
        query: &str,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        let variables = search_variables(kind, query, page, PAGE_SIZE);
        self.page(search_query(), variables, page).await
    }

    async fn match_titles(
        &self,
        kind: MediaKind,
        titles: &[String],
    ) -> Result<Vec<Vec<MediaSummary>>, SourceError> {
        match &self.titles {
            Some(cache) => match_remembered(&self.graphql, cache, kind, titles).await,
            None => match_all(&self.graphql, kind, titles).await,
        }
    }

    async fn genre_covers(
        &self,
        kind: MediaKind,
        genres: &[String],
    ) -> Result<Vec<Vec<String>>, SourceError> {
        fetch_covers(&self.graphql, kind, genres).await
    }

    async fn profile(&self, kind: ProfileKind, id: u64) -> Result<Profile, SourceError> {
        fetch_profile(&self.graphql, kind, id).await
    }

    async fn search_profiles(
        &self,
        kind: ProfileKind,
        query: &str,
    ) -> Result<Vec<ProfileSummary>, SourceError> {
        fetch_people(&self.graphql, kind, query).await
    }

    async fn discover(
        &self,
        kind: MediaKind,
        filter: &Discover,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        let country = (kind == MediaKind::Anime).then_some(ANIME_COUNTRY);
        let variables = discover_variables(kind, filter, page, PAGE_SIZE, country);
        self.page(discover_query(), variables, page).await
    }

    async fn season_chain(
        &self,
        id: MediaId,
        title: Option<&str>,
    ) -> Result<Vec<MediaSummary>, SourceError> {
        fetch_season_chain(&self.graphql, id, title).await
    }

    async fn comic_formats(
        &self,
        ids: &[MediaId],
    ) -> Result<Vec<(MediaId, Option<MediaFormat>)>, SourceError> {
        fetch_comic_formats(&self.graphql, ids).await
    }
}
