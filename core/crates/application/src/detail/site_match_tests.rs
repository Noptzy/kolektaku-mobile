use std::sync::Arc;

use domain::error::SourceError;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaRef, MediaSummary, MediaTitle};
use domain::source::{ItemId, SourceDetail, SourceId, SourceItem};

use super::{MediaView, MediaViewer};
use crate::ports::SourceProvider;
use crate::sources::{ResolveSources, SourceDirectory, SourceHealth};
use crate::testing::{FakeCatalog, FakeClock, FakeSource, MemoryLinkStore};

const TITLE: &str = "Tokyo Ghoul";

fn ghoul() -> MediaSummary {
    let id = MediaId::new(20605).unwrap();
    MediaSummary::new(id, MediaKind::Anime, MediaTitle::new(TITLE))
}

fn catalog_naming(title: &str, found: MediaSummary) -> FakeCatalog {
    FakeCatalog::new()
        .with_detail(MediaDetail::new(found.clone()))
        .with_candidates(MediaKind::Anime, title, vec![found])
}

fn page(catalog_id: Option<u64>) -> SourceDetail {
    let mut page = SourceDetail::new(SourceItem::new(ItemId::new("ghoul"), TITLE));
    page.catalog_id = catalog_id;
    page
}

async fn opened(catalog: Arc<FakeCatalog>, page: SourceDetail) -> MediaView {
    let source = FakeSource::new("a", MediaKind::Anime).with_detail(page);
    let providers: Vec<Arc<dyn SourceProvider>> = vec![Arc::new(source)];
    let clock = Arc::new(FakeClock::at(1_000));
    let resolver = Arc::new(ResolveSources::new(
        providers.clone(),
        Arc::new(MemoryLinkStore::new()),
        Arc::new(SourceHealth::new(clock.clone())),
        clock,
    ));
    let directory = Arc::new(SourceDirectory::new(providers));
    let reference = MediaRef::source(SourceId::new("a"), ItemId::new("ghoul"));
    MediaViewer::new(catalog, resolver, directory)
        .execute(MediaKind::Anime, &reference)
        .await
        .unwrap()
}

fn known_id(view: &MediaView) -> Option<u64> {
    match view {
        MediaView::Catalog(view) => Some(view.detail.summary.id.get()),
        MediaView::Site(_) => None,
    }
}

#[tokio::test]
async fn a_site_page_the_catalog_knows_opens_as_the_full_title() {
    let catalog = Arc::new(catalog_naming(TITLE, ghoul()));
    let view = opened(catalog, page(None)).await;
    assert_eq!(known_id(&view), Some(20605));
}

#[tokio::test]
async fn a_number_written_on_the_page_needs_no_search() {
    let catalog = Arc::new(FakeCatalog::new().with_detail(MediaDetail::new(ghoul())));
    let view = opened(catalog, page(Some(20605))).await;
    assert_eq!(known_id(&view), Some(20605));
}

#[tokio::test]
async fn a_look_alike_never_takes_the_place_of_the_page() {
    let mut other = ghoul();
    other.title = MediaTitle::new("Tokyo Revengers");
    let catalog = Arc::new(catalog_naming(TITLE, other));
    assert_eq!(known_id(&opened(catalog, page(None)).await), None);
}

#[tokio::test]
async fn a_catalog_that_is_down_leaves_the_site_page() {
    let catalog = Arc::new(catalog_naming(TITLE, ghoul()));
    catalog.set_failure(Some(SourceError::Network("down".into())));
    assert_eq!(known_id(&opened(catalog, page(None)).await), None);
}
