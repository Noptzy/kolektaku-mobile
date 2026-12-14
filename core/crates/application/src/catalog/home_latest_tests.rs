use std::time::Duration;

use domain::media::MediaKind;

use super::{LatestMatching, QUICK_SITE_WAIT, latest_part};
use crate::catalog::search_test_support::{item, source};
use crate::ports::SourceProvider;
use crate::testing::FakeCatalog;

fn sites(slow_by: Duration) -> Vec<std::sync::Arc<dyn SourceProvider>> {
    vec![
        std::sync::Arc::new(source("quick").with_latest(vec![item("1/alpha", "Alpha")])),
        std::sync::Arc::new(
            source("slow")
                .with_latest(vec![item("2/beta", "Beta")])
                .with_latest_delay(slow_by),
        ),
    ]
}

#[tokio::test(start_paused = true)]
async fn the_quick_preview_does_not_wait_for_a_slow_site() {
    let started = tokio::time::Instant::now();
    let latest = latest_part(
        &FakeCatalog::new(),
        &sites(Duration::from_secs(90)),
        MediaKind::Anime,
        1_000,
        LatestMatching::SitesOnly,
    )
    .await;
    assert!(started.elapsed() <= QUICK_SITE_WAIT + Duration::from_millis(10));
    let cards = latest.section.unwrap().cards;
    assert_eq!(cards.len(), 1);
    assert_eq!(cards[0].title, "Alpha");
}

#[tokio::test(start_paused = true)]
async fn a_site_answering_in_time_is_still_included() {
    let latest = latest_part(
        &FakeCatalog::new(),
        &sites(Duration::from_secs(2)),
        MediaKind::Anime,
        1_000,
        LatestMatching::SitesOnly,
    )
    .await;
    assert_eq!(latest.section.unwrap().cards.len(), 2);
}
