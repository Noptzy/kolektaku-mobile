use std::future::Future;
use std::sync::Arc;

use domain::error::SourceError;
use serde::Serialize;
use serde::de::DeserializeOwned;

use crate::http::ResponseCache;

pub const LONGEST_KEEP_SECS: u64 = 150 * 24 * 60 * 60;
const REFRESH_KEEP_SECS: u64 = 10 * 60;

#[derive(Clone)]
pub struct CatalogMemory {
    cache: Arc<ResponseCache>,
    longest_fresh: u64,
}

impl CatalogMemory {
    pub fn new(cache: Arc<ResponseCache>) -> Self {
        Self {
            cache,
            longest_fresh: LONGEST_KEEP_SECS,
        }
    }

    pub fn refreshing(mut self) -> Self {
        self.longest_fresh = REFRESH_KEEP_SECS;
        self
    }

    pub async fn recall<T, F>(
        &self,
        key: &str,
        keep_for: fn(&T) -> u64,
        fetch: F,
    ) -> Result<T, SourceError>
    where
        T: Serialize + DeserializeOwned,
        F: Future<Output = Result<T, SourceError>>,
    {
        let known = self.known::<T>(key).await;
        if let Some((value, age)) = known {
            if age < keep_for(&value).min(self.longest_fresh) {
                return Ok(value);
            }
            return match fetch.await {
                Ok(fresh) => Ok(self.keep(key, fresh).await),
                Err(_) => Ok(value),
            };
        }
        Ok(self.keep(key, fetch.await?).await)
    }

    pub async fn remembered<T: DeserializeOwned>(&self, key: &str) -> Option<T> {
        self.known(key).await.map(|(value, _)| value)
    }

    async fn known<T: DeserializeOwned>(&self, key: &str) -> Option<(T, u64)> {
        let hit = self.cache.lookup(key).await?;
        if hit.age_secs >= LONGEST_KEEP_SECS {
            return None;
        }
        Some((serde_json::from_str(&hit.body).ok()?, hit.age_secs))
    }

    async fn keep<T: Serialize>(&self, key: &str, value: T) -> T {
        if let Ok(body) = serde_json::to_string(&value) {
            self.cache.store(key, &body).await;
        }
        value
    }
}

#[cfg(test)]
mod tests {
    use application::testing::FakeClock;

    use super::*;
    use crate::storage::Database;

    fn memory() -> (CatalogMemory, Arc<FakeClock>) {
        let clock = Arc::new(FakeClock::at(1_000));
        let database = Database::in_memory().unwrap();
        let cache = ResponseCache::in_database(database, "extras", clock.clone(), 10);
        (CatalogMemory::new(Arc::new(cache)), clock)
    }

    fn an_hour(_: &u32) -> u64 {
        3_600
    }

    fn down() -> SourceError {
        SourceError::Network("down".into())
    }

    #[tokio::test]
    async fn a_known_value_is_reused_until_it_expires() {
        let (memory, clock) = memory();
        let ask = |value| memory.recall("k", an_hour, async move { Ok(value) });
        assert_eq!(memory.remembered::<u32>("k").await, None);
        assert_eq!(ask(1).await, Ok(1));
        assert_eq!(memory.remembered("k").await, Some(1));
        clock.advance(3_599);
        assert_eq!(ask(2).await, Ok(1));
        clock.advance(1);
        assert_eq!(ask(3).await, Ok(3));
    }

    #[tokio::test]
    async fn an_expired_value_still_helps_when_the_service_is_down_but_never_forever() {
        let (memory, clock) = memory();
        let ask = |reply| memory.recall("k", an_hour, async move { reply });
        assert_eq!(ask(Ok(1)).await, Ok(1));
        clock.advance(7_200);
        assert_eq!(ask(Err(down())).await, Ok(1));
        clock.advance(LONGEST_KEEP_SECS);
        assert_eq!(ask(Err(down())).await, Err(down()));
    }

    #[tokio::test]
    async fn a_refresh_trusts_only_very_recent_values() {
        let (memory, clock) = memory();
        memory.recall("k", an_hour, async { Ok(1) }).await.unwrap();
        clock.advance(REFRESH_KEEP_SECS);
        let refreshing = memory.clone().refreshing();
        let fresh = refreshing.recall("k", an_hour, async { Ok(2) }).await;
        assert_eq!(fresh, Ok(2));
    }

    #[test]
    fn nothing_outlives_the_six_months_the_terms_allow() {
        const { assert!(LONGEST_KEEP_SECS < 180 * 24 * 60 * 60) };
    }
}
