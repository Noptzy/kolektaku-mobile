use std::sync::Arc;

use domain::error::SourceError;
use domain::media::{MediaKind, MediaListKind};

use super::home_feed_support::full_catalog;
use super::home_parts::fresh_for_secs;
use super::search_test_support::{anime, item, source};
use super::{HomePart, HomeParts, HomeSection, HomeSectionId, MediaCard};
use crate::ports::{SourceProvider, StoredHome};
use crate::testing::{FakeCatalog, FakeClock, FakeSource, MemoryHomeSnapshots};

const NOW: u64 = 1_000_000;

struct Rig {
    parts: HomeParts<FakeCatalog, MemoryHomeSnapshots>,
    catalog: Arc<FakeCatalog>,
    snapshots: Arc<MemoryHomeSnapshots>,
}

fn rig(catalog: FakeCatalog, snapshots: MemoryHomeSnapshots, sources: Vec<FakeSource>) -> Rig {
    let catalog = Arc::new(catalog);
    let snapshots = Arc::new(snapshots);
    let providers: Vec<Arc<dyn SourceProvider>> = sources
        .into_iter()
        .map(|source| Arc::new(source) as Arc<dyn SourceProvider>)
        .collect();
    let parts = HomeParts::new(
        catalog.clone(),
        providers,
        snapshots.clone(),
        Arc::new(FakeClock::at(NOW)),
    );
    Rig {
        parts,
        catalog,
        snapshots,
    }
}

fn old_top(age_secs: u64) -> StoredHome {
    StoredHome {
        sections: vec![HomeSection {
            id: HomeSectionId::Trending,
            cards: vec![MediaCard::of_media(anime(9, "Old", &[]))],
        }],
        fetched_at_secs: NOW - age_secs,
    }
}

fn titles(sections: &[HomeSection]) -> Vec<String> {
    sections
        .iter()
        .flat_map(|section| section.cards.iter().map(|card| card.title.clone()))
        .collect()
}

#[tokio::test]
async fn a_fresh_snapshot_is_shown_without_asking_the_catalog() {
    let snapshots = MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Top, old_top(60));
    let rig = rig(full_catalog(), snapshots, vec![]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Top, false)
        .await
        .unwrap();
    assert_eq!(titles(&outcome.sections), vec!["Old"]);
    assert!(outcome.fresh);
    assert!(rig.catalog.calls().is_empty());
}

#[tokio::test]
async fn a_stale_snapshot_is_fetched_again_and_stored() {
    let age = fresh_for_secs(HomePart::Top) + 1;
    let snapshots = MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Top, old_top(age));
    let rig = rig(full_catalog(), snapshots, vec![]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Top, false)
        .await
        .unwrap();
    assert!(titles(&outcome.sections).contains(&"Alpha".to_string()));
    assert_eq!(outcome.fetched_at_secs, NOW);
    let kept = rig.snapshots.get(MediaKind::Anime, HomePart::Top).unwrap();
    assert_eq!(kept.fetched_at_secs, NOW);
}

#[tokio::test]
async fn forcing_fetches_even_a_fresh_part() {
    let snapshots = MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Top, old_top(60));
    let rig = rig(full_catalog(), snapshots, vec![]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Top, true)
        .await
        .unwrap();
    assert!(!titles(&outcome.sections).contains(&"Old".to_string()));
    assert_eq!(rig.snapshots.writes(), 1);
}

#[tokio::test]
async fn a_failing_catalog_falls_back_to_the_old_snapshot() {
    let catalog = full_catalog().failing_with(SourceError::RateLimited {
        retry_after_secs: Some(30),
    });
    let snapshots =
        MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Top, old_top(1_000_000));
    let rig = rig(catalog, snapshots, vec![]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Top, true)
        .await
        .unwrap();
    assert_eq!(titles(&outcome.sections), vec!["Old"]);
    assert!(!outcome.fresh);
    assert_eq!(outcome.notices.len(), 1);
}

#[tokio::test]
async fn a_failing_catalog_with_nothing_stored_is_an_error() {
    let catalog = full_catalog().failing_with(SourceError::Network("offline".into()));
    let rig = rig(catalog, MemoryHomeSnapshots::new(), vec![]);
    let result = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Rest, false)
        .await;
    assert_eq!(result, Err(SourceError::Network("offline".into())));
}

#[tokio::test]
async fn the_rest_part_holds_the_season_and_popular_lists() {
    let rig = rig(full_catalog(), MemoryHomeSnapshots::new(), vec![]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Rest, false)
        .await
        .unwrap();
    let ids: Vec<HomeSectionId> = outcome.sections.iter().map(|section| section.id).collect();
    assert_eq!(ids, vec![HomeSectionId::Seasonal, HomeSectionId::Popular]);
}

#[tokio::test]
async fn the_latest_part_does_not_wait_for_catalog_lists() {
    let catalog = FakeCatalog::new()
        .with_list(
            MediaKind::Anime,
            MediaListKind::Trending,
            vec![anime(1, "Alpha", &[])],
        )
        .with_candidates(MediaKind::Anime, "Alpha", vec![anime(1, "Alpha", &[])]);
    let sources = vec![source("a").with_latest(vec![item("1/alpha", "Alpha")])];
    let rig = rig(catalog, MemoryHomeSnapshots::new(), sources);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Latest, false)
        .await
        .unwrap();
    assert_eq!(outcome.sections[0].id, HomeSectionId::Latest);
    assert!(
        rig.catalog
            .calls()
            .iter()
            .all(|call| !call.starts_with("list "))
    );
}

#[tokio::test]
async fn sites_that_all_fail_fall_back_to_the_stored_latest_part() {
    let stored = StoredHome {
        sections: vec![HomeSection {
            id: HomeSectionId::Latest,
            cards: vec![MediaCard::of_media(anime(3, "Kept", &[]))],
        }],
        fetched_at_secs: NOW - 10_000,
    };
    let snapshots = MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Latest, stored);
    let broken = source("a").failing_with(SourceError::Unavailable("down".into()));
    let rig = rig(full_catalog(), snapshots, vec![broken]);
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Latest, false)
        .await
        .unwrap();
    assert_eq!(titles(&outcome.sections), vec!["Kept"]);
    assert!(!outcome.fresh);
}

#[tokio::test]
async fn a_stored_part_reports_whether_it_is_still_fresh() {
    let age = fresh_for_secs(HomePart::Top) + 1;
    let snapshots = MemoryHomeSnapshots::new().with(MediaKind::Anime, HomePart::Top, old_top(age));
    let rig = rig(full_catalog(), snapshots, vec![]);
    let stored = rig
        .parts
        .stored(MediaKind::Anime, HomePart::Top)
        .await
        .unwrap();
    assert!(!stored.fresh);
    assert!(
        rig.parts
            .stored(MediaKind::Manga, HomePart::Top)
            .await
            .is_none()
    );
}

#[tokio::test]
async fn the_quick_latest_part_shows_site_cards_without_the_catalog_and_keeps_nothing() {
    let sources =
        vec![source("a").with_latest(vec![item("1/alpha", "Alpha"), item("2/beta", "Beta")])];
    let rig = rig(full_catalog(), MemoryHomeSnapshots::new(), sources);
    let outcome = rig.parts.quick_latest(MediaKind::Anime).await;
    assert_eq!(titles(&outcome.sections), vec!["Alpha", "Beta"]);
    assert!(
        outcome.sections[0]
            .cards
            .iter()
            .all(|card| card.summary.is_none())
    );
    assert!(rig.catalog.calls().is_empty());
    assert_eq!(rig.snapshots.writes(), 0);
}

#[tokio::test]
async fn the_home_latest_part_shows_at_most_twelve_titles_per_site() {
    let many: Vec<_> = (0..20)
        .map(|index| {
            item(
                &format!("{index}/show"),
                &format!("Unrelated Show Number {index}"),
            )
        })
        .collect();
    let rig = rig(
        FakeCatalog::new(),
        MemoryHomeSnapshots::new(),
        vec![source("a").with_latest(many)],
    );
    let outcome = rig
        .parts
        .refresh(MediaKind::Anime, HomePart::Latest, false)
        .await
        .unwrap();
    assert!(outcome.sections[0].cards.len() <= 12);
}

#[tokio::test]
async fn new_episodes_are_matched_through_the_matcher_catalog() {
    let screen = Arc::new(full_catalog());
    let matcher = Arc::new(full_catalog());
    let sources: Vec<Arc<dyn SourceProvider>> = vec![Arc::new(
        source("a").with_latest(vec![item("1/alpha", "Alpha")]),
    )];
    let parts = HomeParts::new(
        screen.clone(),
        sources,
        Arc::new(MemoryHomeSnapshots::new()),
        Arc::new(FakeClock::at(NOW)),
    )
    .with_matcher(matcher.clone());
    parts
        .refresh(MediaKind::Anime, HomePart::Latest, true)
        .await
        .unwrap();
    let matched = |catalog: &FakeCatalog| {
        catalog
            .calls()
            .iter()
            .filter(|call| call.starts_with("match_titles"))
            .count()
    };
    assert_eq!(matched(&screen), 0);
    assert!(matched(&matcher) > 0);
}
