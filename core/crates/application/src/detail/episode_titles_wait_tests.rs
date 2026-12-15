use std::sync::Arc;
use std::time::Duration;

use domain::media::{
    EpisodeInfo, MediaDetail, MediaId, MediaKind, MediaRef, MediaSummary, MediaTitle,
};

use super::media_viewer::EPISODE_TITLES_WAIT;
use super::{MediaView, MediaViewer};
use crate::ports::SourceProvider;
use crate::sources::{ResolveSources, SourceDirectory, SourceHealth};
use crate::testing::{FakeCatalog, FakeClock, MemoryLinkStore};

fn viewer(catalog: FakeCatalog) -> MediaViewer<FakeCatalog, MemoryLinkStore> {
    let providers: Vec<Arc<dyn SourceProvider>> = Vec::new();
    let clock = Arc::new(FakeClock::at(1_000));
    let resolver = Arc::new(ResolveSources::new(
        providers.clone(),
        Arc::new(MemoryLinkStore::new()),
        Arc::new(SourceHealth::new(clock.clone())),
        clock,
    ));
    MediaViewer::new(
        Arc::new(catalog),
        resolver,
        Arc::new(SourceDirectory::new(providers)),
    )
}

#[tokio::test(start_paused = true)]
async fn slow_episode_titles_never_hold_the_detail_back() {
    let id = MediaId::new(7).unwrap();
    let mut detail = MediaDetail::new(MediaSummary::new(
        id,
        MediaKind::Anime,
        MediaTitle::new("X"),
    ));
    detail.episodes = vec![EpisodeInfo::new(1.0, "")];
    let catalog = FakeCatalog::new()
        .with_detail(detail)
        .with_episode_titles(id, vec![EpisodeInfo::new(1.0, "Judul")])
        .with_slow_episode_titles(Duration::from_secs(120));
    let started = tokio::time::Instant::now();
    let view = viewer(catalog)
        .execute(MediaKind::Anime, &MediaRef::catalog(id))
        .await
        .unwrap();
    assert!(started.elapsed() <= EPISODE_TITLES_WAIT + Duration::from_millis(10));
    let MediaView::Catalog(view) = view else {
        panic!("expected a catalog view");
    };
    assert_eq!(view.detail.episodes[0].title, "");
}
