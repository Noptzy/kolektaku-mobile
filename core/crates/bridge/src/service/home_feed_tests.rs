use std::sync::Arc;
use std::sync::atomic::{AtomicUsize, Ordering};

use application::catalog::HomePart;
use application::ports::BoxFuture;
use application::ports::{HomeSnapshots, StoredHome};
use application::testing::FakeCatalog;
use domain::error::SourceError;
use domain::media::MediaKind;
use infrastructure::http::{HttpClient, HttpRequest, HttpResponse};
use infrastructure::storage::{Database, SqliteHomeSnapshots, export_home_seed};

use super::{feed_due, sync_feed};
use crate::service::service_support::{Folder, state_with_catalog};

struct FeedHttp {
    body: String,
    asked: AtomicUsize,
}

impl FeedHttp {
    fn answering(body: String) -> Arc<Self> {
        Arc::new(Self {
            body,
            asked: AtomicUsize::new(0),
        })
    }
}

impl HttpClient for FeedHttp {
    fn send(&self, _request: HttpRequest) -> BoxFuture<'_, Result<HttpResponse, SourceError>> {
        self.asked.fetch_add(1, Ordering::SeqCst);
        let body = self.body.clone();
        Box::pin(async move { Ok(HttpResponse::new(200, body)) })
    }
}

async fn feed_at(fetched_at_secs: u64) -> String {
    let database = Database::in_memory().unwrap();
    let home = SqliteHomeSnapshots::new(database.clone());
    let stored = StoredHome {
        sections: Vec::new(),
        fetched_at_secs,
    };
    home.write(MediaKind::Anime, HomePart::Latest, stored)
        .await
        .unwrap();
    export_home_seed(&database).await.unwrap()
}

#[test]
fn the_feed_is_asked_for_at_most_every_five_minutes() {
    assert!(feed_due(0, 100));
    assert!(!feed_due(1_000, 1_299));
    assert!(feed_due(1_000, 1_300));
}

#[tokio::test]
async fn a_newer_part_from_the_feed_is_kept_and_asked_for_once() {
    let folder = Folder::new();
    let mut state = state_with_catalog(&folder, FakeCatalog::new()).await;
    let now = state.clock.now_secs();
    let http = FeedHttp::answering(feed_at(now).await);
    state.http = http.clone();
    assert_eq!(sync_feed(&state).await, 1);
    assert_eq!(sync_feed(&state).await, 0);
    assert_eq!(http.asked.load(Ordering::SeqCst), 1);
    let kept = state
        .home_snapshots
        .read(MediaKind::Anime, HomePart::Latest)
        .await
        .unwrap()
        .unwrap();
    assert_eq!(kept.fetched_at_secs, now);
}

#[tokio::test]
async fn offline_never_asks_for_the_feed() {
    let folder = Folder::new();
    let mut state = state_with_catalog(&folder, FakeCatalog::new()).await;
    let http = FeedHttp::answering("[]".into());
    state.http = http.clone();
    state.network.set_offline(true);
    assert_eq!(sync_feed(&state).await, 0);
    assert_eq!(http.asked.load(Ordering::SeqCst), 0);
}
