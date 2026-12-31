use std::sync::Arc;
use std::time::Duration;

use application::ports::MetadataCatalog;
use domain::error::SourceError;
use domain::media::{
    Discover, EpisodeInfo, MediaDetail, MediaFormat, MediaId, MediaKind, MediaListKind, MediaPage,
    MediaSummary, Profile, ProfileKind, ProfileSummary,
};
use tokio::task::JoinHandle;
use tokio::time::{Instant, timeout_at};

use super::enrich::{add_mal, add_story};
use super::extras::CatalogExtras;
use super::story::Story;
use crate::catalog::anilist::AniListCatalog;
use crate::catalog::anizip::merge_pictures;
use crate::catalog::mal_api::MalAnime;
use crate::catalog::title_links::TitleHint;

const DETAIL_WAIT: Duration = Duration::from_millis(2_500);
const EPISODES_WAIT: Duration = Duration::from_secs(4);

type Pending<T> = JoinHandle<Option<T>>;

pub struct BlendedCatalog {
    base: AniListCatalog,
    extras: Arc<CatalogExtras>,
}

async fn arrived<T>(pending: Option<Pending<T>>, deadline: Instant) -> Option<T> {
    timeout_at(deadline, pending?).await.ok()?.ok()?
}

impl BlendedCatalog {
    pub fn new(base: AniListCatalog, extras: Arc<CatalogExtras>) -> Self {
        Self { base, extras }
    }

    fn ask_story(
        &self,
        kind: MediaKind,
        id: MediaId,
        hint: Option<TitleHint>,
    ) -> Option<Pending<Story>> {
        let wanted = kind == MediaKind::Anime && self.extras.tells_stories();
        let extras = self.extras.clone();
        wanted
            .then(|| tokio::spawn(async move { extras.story(id.get(), hint.as_ref()).await.ok()? }))
    }

    fn ask_anime(&self, kind: MediaKind, id: MediaId) -> Option<Pending<MalAnime>> {
        let wanted = kind == MediaKind::Anime && self.extras.knows_anime();
        let extras = self.extras.clone();
        wanted.then(|| tokio::spawn(async move { extras.anime_of(id.get()).await.ok()? }))
    }
}

impl MetadataCatalog for BlendedCatalog {
    async fn detail(&self, kind: MediaKind, id: MediaId) -> Result<MediaDetail, SourceError> {
        let mut detail = self.detail_fast(kind, id).await?;
        detail.episodes = self.episode_titles(&detail).await;
        Ok(detail)
    }

    async fn detail_fast(&self, kind: MediaKind, id: MediaId) -> Result<MediaDetail, SourceError> {
        let (story, anime) = (self.ask_story(kind, id, None), self.ask_anime(kind, id));
        let mut detail = self.base.detail_fast(kind, id).await?;
        let deadline = Instant::now() + DETAIL_WAIT;
        if let Some(anime) = arrived(anime, deadline).await {
            add_mal(&mut detail, anime);
        }
        let mut story = arrived(story, deadline).await;
        if story.is_none() {
            let searched = self.ask_story(kind, id, TitleHint::of(&detail));
            story = arrived(searched, deadline).await;
        }
        if let Some(story) = story {
            add_story(&mut detail, story);
        }
        Ok(detail)
    }

    async fn episode_titles(&self, detail: &MediaDetail) -> Vec<EpisodeInfo> {
        let hint = TitleHint::of(detail);
        let story = self.ask_story(detail.summary.kind, detail.summary.id, hint);
        let deadline = Instant::now() + EPISODES_WAIT;
        let (known, story) =
            tokio::join!(self.base.episode_titles(detail), arrived(story, deadline));
        match story {
            Some(story) => merge_pictures(story.episodes, known),
            None => known,
        }
    }

    async fn list(
        &self,
        kind: MediaKind,
        list: MediaListKind,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        self.base.list(kind, list, page).await
    }

    async fn lists(
        &self,
        kind: MediaKind,
        lists: &[MediaListKind],
    ) -> Result<Vec<MediaPage>, SourceError> {
        self.base.lists(kind, lists).await
    }

    async fn search(
        &self,
        kind: MediaKind,
        query: &str,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        self.base.search(kind, query, page).await
    }

    async fn match_titles(
        &self,
        kind: MediaKind,
        titles: &[String],
    ) -> Result<Vec<Vec<MediaSummary>>, SourceError> {
        self.base.match_titles(kind, titles).await
    }

    async fn genre_covers(
        &self,
        kind: MediaKind,
        genres: &[String],
    ) -> Result<Vec<Vec<String>>, SourceError> {
        self.base.genre_covers(kind, genres).await
    }

    async fn profile(&self, kind: ProfileKind, id: u64) -> Result<Profile, SourceError> {
        self.base.profile(kind, id).await
    }

    async fn search_profiles(
        &self,
        kind: ProfileKind,
        query: &str,
    ) -> Result<Vec<ProfileSummary>, SourceError> {
        self.base.search_profiles(kind, query).await
    }

    async fn discover(
        &self,
        kind: MediaKind,
        filter: &Discover,
        page: u32,
    ) -> Result<MediaPage, SourceError> {
        self.base.discover(kind, filter, page).await
    }

    async fn season_chain(
        &self,
        id: MediaId,
        title: Option<&str>,
    ) -> Result<Vec<MediaSummary>, SourceError> {
        self.base.season_chain(id, title).await
    }

    async fn comic_formats(
        &self,
        ids: &[MediaId],
    ) -> Result<Vec<(MediaId, Option<MediaFormat>)>, SourceError> {
        self.base.comic_formats(ids).await
    }
}
