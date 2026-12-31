use std::sync::Arc;

use application::ports::Clock;
use infrastructure::catalog::access::{CatalogAccess, catalog_defaults};
use infrastructure::catalog::anilist::AniListCatalog;
use infrastructure::catalog::blended::{BlendedCatalog, CatalogExtras};
use infrastructure::catalog::memory::{CatalogMemory, LONGEST_KEEP_SECS};
use infrastructure::config::{RemoteConfig, merge};
use infrastructure::http::{
    BudgetSettings, HttpClient, RateLimitSettings, RateLimitedClient, RequestBudget, ResponseCache,
    SystemPause,
};
use infrastructure::storage::{Database, SqliteDetailSnapshots, SqliteLibraryRepository};

use crate::service::catalog_keys::load_keys;

const EXTRAS_CAPACITY: usize = 1_500;

const TMDB_PACE: BudgetSettings = BudgetSettings {
    per_minute: 1_200.0,
    burst: 40.0,
    screen_reserve: 10.0,
    server_floor: 0.0,
    background_per_minute: 300.0,
    background_burst: 20.0,
};

const MAL_PACE: BudgetSettings = BudgetSettings {
    per_minute: 60.0,
    burst: 10.0,
    screen_reserve: 3.0,
    server_floor: 0.0,
    background_per_minute: 30.0,
    background_burst: 5.0,
};

fn paced(http: &Arc<dyn HttpClient>, pace: BudgetSettings) -> Arc<dyn HttpClient> {
    let pause = Arc::new(SystemPause);
    let budget = Arc::new(RequestBudget::new(pause.clone(), pace));
    let client = RateLimitedClient::new(http.clone(), pause, RateLimitSettings::default());
    Arc::new(client.with_budget(budget))
}

pub(crate) struct CatalogKit {
    pub access: CatalogAccess,
    pub stored: Arc<CatalogExtras>,
    refreshing: Arc<CatalogExtras>,
}

impl CatalogKit {
    pub async fn assemble(
        database: &Database,
        http: &Arc<dyn HttpClient>,
        clock: &Arc<dyn Clock>,
        remote: Option<&RemoteConfig>,
    ) -> Self {
        let settings = merge(&catalog_defaults(), remote).settings;
        let access = CatalogAccess::new(paced(http, TMDB_PACE), paced(http, MAL_PACE), &settings);
        let library = SqliteLibraryRepository::new(database.clone(), clock.clone());
        load_keys(&library, &access.keys).await;
        let cache = Arc::new(ResponseCache::in_database(
            database.clone(),
            "extras",
            clock.clone(),
            EXTRAS_CAPACITY,
        ));
        tokio::spawn(forget_old_answers(
            database.clone(),
            cache.clone(),
            clock.now_secs(),
        ));
        let memory = CatalogMemory::new(cache);
        let extras = |memory| {
            let (tmdb, mal) = (access.tmdb.clone(), access.mal.clone());
            Arc::new(CatalogExtras::new(tmdb, mal, http.clone(), memory))
        };
        Self {
            stored: extras(memory.clone()),
            refreshing: extras(memory.refreshing()),
            access,
        }
    }

    pub fn blend(&self, base: AniListCatalog) -> BlendedCatalog {
        BlendedCatalog::new(base, self.stored.clone())
    }

    pub fn blend_refreshing(&self, base: AniListCatalog) -> BlendedCatalog {
        BlendedCatalog::new(base, self.refreshing.clone())
    }
}

async fn forget_old_answers(database: Database, cache: Arc<ResponseCache>, now_secs: u64) {
    cache.expire(LONGEST_KEEP_SECS).await;
    cache.prune().await;
    let oldest = now_secs.saturating_sub(LONGEST_KEEP_SECS);
    let _ = SqliteDetailSnapshots::new(database)
        .forget_before(oldest)
        .await;
}

#[cfg(test)]
mod tests {
    use application::testing::FakeClock;
    use domain::library::LibraryRepository;
    use infrastructure::config::CatalogService;
    use infrastructure::http::HttpResponse;

    use super::*;
    use crate::service::service_support::ScriptedHttp;

    #[tokio::test]
    async fn saved_keys_are_ready_before_the_first_screen() {
        let database = Database::in_memory().unwrap();
        let clock: Arc<dyn Clock> = Arc::new(FakeClock::at(1_000));
        let library = SqliteLibraryRepository::new(database.clone(), clock.clone());
        library
            .set_preference("catalogKeyMal", "uji")
            .await
            .unwrap();
        let http: Arc<dyn HttpClient> = Arc::new(ScriptedHttp(Ok(HttpResponse::new(200, "{}"))));
        let kit = CatalogKit::assemble(&database, &http, &clock, None).await;
        assert!(kit.access.keys.is_set(CatalogService::Mal));
        assert!(!kit.access.keys.is_set(CatalogService::Tmdb));
    }
}
