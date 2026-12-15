use std::time::Duration;

use application::ports::MetadataCatalog;
use infrastructure::config::HOME_FEED_URL;
use infrastructure::http::HttpRequest;

use crate::state::AppState;

const FEED_WAIT: Duration = Duration::from_secs(4);
const FEED_EVERY_SECS: u64 = 5 * 60;

pub fn feed_due(last_secs: u64, now_secs: u64) -> bool {
    last_secs == 0 || now_secs.saturating_sub(last_secs) >= FEED_EVERY_SECS
}

pub async fn sync_feed<C: MetadataCatalog + 'static>(state: &AppState<C>) -> usize {
    if state.network.is_offline() {
        return 0;
    }
    let mut last = state.home_locks.feed_turn().await;
    let now = state.clock.now_secs();
    if !feed_due(*last, now) {
        return 0;
    }
    *last = now;
    let asked = state.http.send(HttpRequest::get(HOME_FEED_URL));
    let Ok(Ok(response)) = tokio::time::timeout(FEED_WAIT, asked).await else {
        return 0;
    };
    if !response.is_success() {
        return 0;
    }
    state
        .home_snapshots
        .adopt(&response.body)
        .await
        .unwrap_or(0)
}

#[cfg(test)]
#[path = "home_feed_tests.rs"]
mod tests;
