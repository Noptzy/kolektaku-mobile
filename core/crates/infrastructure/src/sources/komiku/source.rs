use std::sync::Arc;

use application::ports::{BoxFuture, Clock, PageSource, SourceProvider};
use domain::error::SourceError;
use domain::media::MediaKind;
use domain::source::{
    Capabilities, ChapterPages, Genre, ItemId, SourceDetail, SourceId, SourceInfo, SourceOrder,
    SourcePage, SourceSearch, StreamSupport, Unit,
};

use super::detail::{parse_chapters, parse_detail, parse_pages};
use super::ids::title_slug;
use super::listing::{parse_genres, parse_listing};
use super::urls::{KomikuUrls, Shelf};
use crate::http::HttpClient;
use crate::sources::support::PageFetcher;

pub const KOMIKU_ID: &str = "komiku";

pub struct KomikuSource {
    info: SourceInfo,
    urls: KomikuUrls,
    pages: PageFetcher,
}

impl KomikuSource {
    pub fn new(
        http: Arc<dyn HttpClient>,
        clock: Arc<dyn Clock>,
        site_url: &str,
        priority: u8,
    ) -> Result<Self, SourceError> {
        Ok(Self {
            info: SourceInfo {
                id: SourceId::new(KOMIKU_ID),
                name: "Komiku".into(),
                kind: MediaKind::Manga,
                priority,
                capabilities: Capabilities::full(StreamSupport::None),
                summary: "Manga berbahasa Indonesia.".into(),
            },
            urls: KomikuUrls::new(site_url)?,
            pages: PageFetcher::new(http, clock),
        })
    }

    async fn shelf(&self, shelf: Shelf<'_>, page: u32) -> Result<SourcePage, SourceError> {
        self.page_at(&self.urls.listing(&shelf, page)?, page).await
    }

    async fn turned_around(&self, shelf: Shelf<'_>, page: u32) -> Result<SourcePage, SourceError> {
        let total_pages = self
            .page_at(&self.urls.listing(&shelf, 1)?, 1)
            .await?
            .total_pages;
        if page > total_pages {
            return Ok(SourcePage {
                items: Vec::new(),
                page,
                total_pages,
            });
        }
        let url = self.urls.listing(&shelf, total_pages + 1 - page)?;
        let mut found = self.page_at(&url, page).await?;
        found.items.reverse();
        Ok(found)
    }

    async fn page_at(&self, url: &str, page: u32) -> Result<SourcePage, SourceError> {
        let parsed = parse_listing(&self.pages.fetch(url).await?)?;
        Ok(SourcePage {
            items: parsed.items,
            page,
            total_pages: parsed.total_pages,
        })
    }

    async fn chapters(&self, item: &str) -> Result<Vec<Unit>, SourceError> {
        let url = self.urls.chapters(item)?;
        let title = title_slug(item).unwrap_or(item);
        parse_chapters(&self.pages.fetch(&url).await?, title)
    }
}

impl SourceProvider for KomikuSource {
    fn info(&self) -> &SourceInfo {
        &self.info
    }

    fn latest(&self, page: u32) -> BoxFuture<'_, Result<SourcePage, SourceError>> {
        Box::pin(async move { self.shelf(Shelf::Newest, page).await })
    }

    fn search(&self, search: SourceSearch) -> BoxFuture<'_, Result<SourcePage, SourceError>> {
        Box::pin(async move {
            let url = self.urls.search(&search.query, search.page.max(1));
            let mut found = self.page_at(&url, search.page.max(1)).await?;
            match search.order {
                SourceOrder::Az => found.items.sort_by(|a, b| a.title.cmp(&b.title)),
                SourceOrder::Za => found.items.sort_by(|a, b| b.title.cmp(&a.title)),
                SourceOrder::Newest | SourceOrder::Oldest => {}
            }
            Ok(found)
        })
    }

    fn detail(&self, item: ItemId) -> BoxFuture<'_, Result<SourceDetail, SourceError>> {
        Box::pin(async move {
            let url = self.urls.detail(item.as_str())?;
            let (body, units) =
                tokio::join!(self.pages.fetch(&url), self.chapters(item.as_str()));
            parse_detail(&body?, item.as_str(), &units.unwrap_or_default())
        })
    }

    fn units(&self, item: ItemId) -> BoxFuture<'_, Result<Vec<Unit>, SourceError>> {
        Box::pin(async move {
            let units = self.chapters(item.as_str()).await?;
            if units.is_empty() {
                return Err(SourceError::MarkupChanged(
                    "chapter list was not found".into(),
                ));
            }
            Ok(units)
        })
    }

    fn genres(&self) -> BoxFuture<'_, Result<Vec<Genre>, SourceError>> {
        Box::pin(async move {
            let url = self.urls.listing(&Shelf::Newest, 1)?;
            parse_genres(&self.pages.fetch(&url).await?)
        })
    }

    fn by_genre(
        &self,
        slug: String,
        page: u32,
        order: SourceOrder,
    ) -> BoxFuture<'_, Result<SourcePage, SourceError>> {
        Box::pin(async move {
            let page = page.max(1);
            match order {
                SourceOrder::Newest => self.shelf(Shelf::Genre(&slug, false), page).await,
                SourceOrder::Az => self.shelf(Shelf::Genre(&slug, true), page).await,
                SourceOrder::Oldest => self.turned_around(Shelf::Genre(&slug, false), page).await,
                SourceOrder::Za => self.turned_around(Shelf::Genre(&slug, true), page).await,
            }
        })
    }

    fn pages(&self) -> Option<&dyn PageSource> {
        Some(self)
    }
}

impl PageSource for KomikuSource {
    fn chapter_pages(&self, chapter: String) -> BoxFuture<'_, Result<ChapterPages, SourceError>> {
        Box::pin(async move {
            let url = self.urls.pages(&chapter)?;
            parse_pages(&self.pages.fetch(&url).await?)
        })
    }
}
