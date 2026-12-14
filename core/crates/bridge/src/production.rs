use std::path::Path;
use std::sync::Arc;

use application::library::MigrateNovelEntries;
use application::ports::Clock;
use domain::library::LibraryRepository;
use infrastructure::catalog::anilist::{
    AniListCatalog, catalog_cost, catalog_refetch, catalog_ttl,
};
use infrastructure::clock::SystemClock;
use infrastructure::config::{ConfigLoader, FileConfigStore, merge};
use infrastructure::http::{
    CachedHttp, DohResolver, GatedClient, HttpClient, Lane, LanedClient, NetworkGate,
    RateLimitSettings, RateLimitedClient, ReqwestClient, ResponseCache, SystemPause,
};
use infrastructure::scene::trace_moe::TraceMoeSceneSearch;
use infrastructure::sources::registry::{SourceEnv, SourceRegistry, all_defaults};
use infrastructure::sources::{doh_hosts, share_page_cache};
use infrastructure::storage::{Database, SqliteLibraryRepository, import_legacy};
use infrastructure::translate::google::GoogleTranslator;
use infrastructure::translate::{CACHE_CAPACITY as TRANSLATION_CACHE_CAPACITY, CachedTranslator};

use crate::error::BridgeError;
use crate::service::home_warmup::warm_home;
use crate::service::network_state::{OFFLINE_ON, OFFLINE_PREFERENCE};
use crate::state::AppState;

const CACHE_CAPACITY: usize = 400;
const PAGE_CACHE_CAPACITY: usize = 600;
const TITLE_CACHE_CAPACITY: usize = 3_000;
const DATABASE_FILE: &str = "kolektaku.db";

const RELEASE_CONFIG_URL: &str =
    "https://github.com/Noptzy/kolektaku-mobile/releases/latest/download/config.json";

pub(crate) async fn open_database(data_dir: &Path) -> Result<Database, BridgeError> {
    let database = Database::open(&data_dir.join(DATABASE_FILE))?;
    import_legacy(&database, data_dir).await?;
    let _ = tokio::fs::remove_dir_all(data_dir.join("cache")).await;
    Ok(database)
}

pub(crate) fn translation_service(
    database: &Database,
    http: &Arc<dyn HttpClient>,
    clock: &Arc<dyn Clock>,
) -> Arc<CachedTranslator> {
    let cache = Arc::new(ResponseCache::in_database(
        database.clone(),
        "translation",
        clock.clone(),
        TRANSLATION_CACHE_CAPACITY,
    ));
    let pruned = cache.clone();
    tokio::spawn(async move {
        pruned.prune().await;
    });
    let online = Arc::new(GoogleTranslator::new(http.clone()));
    Arc::new(CachedTranslator::new(online, cache, clock.clone()))
}

fn anilist(
    catalog_http: Arc<dyn HttpClient>,
    pages: &Arc<dyn HttpClient>,
    clock: &Arc<dyn Clock>,
) -> AniListCatalog {
    AniListCatalog::new(catalog_http, clock.clone()).with_page_client(pages.clone())
}

async fn saved_offline_mode(database: &Database, clock: &Arc<dyn Clock>) -> bool {
    let library = SqliteLibraryRepository::new(database.clone(), clock.clone());
    let saved = library.preference(OFFLINE_PREFERENCE).await.ok().flatten();
    saved.as_deref() == Some(OFFLINE_ON)
}

pub async fn build_production(data_dir: &Path) -> Result<AppState<AniListCatalog>, BridgeError> {
    let clock: Arc<dyn Clock> = Arc::new(SystemClock);
    let network = Arc::new(NetworkGate::new(clock.clone()));
    let doh = Arc::new(DohResolver::new(
        Arc::new(ReqwestClient::standard()?),
        clock.clone(),
    ));
    let transport: Arc<dyn HttpClient> = Arc::new(GatedClient::new(
        Arc::new(ReqwestClient::resolving_with(doh.clone())?),
        network.clone(),
    ));
    let plain: Arc<dyn HttpClient> = transport.clone();
    let scene = Arc::new(TraceMoeSceneSearch::new(
        plain.clone(),
        Arc::new(SystemPause),
    ));
    let rate_limited = Arc::new(
        RateLimitedClient::new(
            transport,
            Arc::new(SystemPause),
            RateLimitSettings::default(),
        )
        .with_cost(catalog_cost),
    );
    let limited: Arc<dyn HttpClient> = rate_limited.clone();
    let background: Arc<dyn HttpClient> =
        Arc::new(LanedClient::new(rate_limited, Lane::Background));
    let database = open_database(data_dir).await?;
    network.set_offline(saved_offline_mode(&database, &clock).await);
    let store = Arc::new(FileConfigStore::new(data_dir.join("config.json")));
    let loader = Arc::new(ConfigLoader::new(plain.clone(), store, RELEASE_CONFIG_URL));
    let cached = loader.cached().await;
    let settings = merge(&all_defaults(), cached.as_ref()).settings;
    doh.set_hosts(doh_hosts(&settings));
    let env = SourceEnv {
        http: plain.clone(),
        clock: clock.clone(),
    };
    let registry = SourceRegistry::build(&env, &settings);
    tokio::spawn(async move {
        loader.refresh().await;
    });
    let cache = Arc::new(ResponseCache::in_database(
        database.clone(),
        "catalog",
        clock.clone(),
        CACHE_CAPACITY,
    ));
    let pruned = cache.clone();
    tokio::spawn(async move {
        pruned.prune().await;
    });
    let pages = Arc::new(ResponseCache::in_database(
        database.clone(),
        "pages",
        clock.clone(),
        PAGE_CACHE_CAPACITY,
    ));
    share_page_cache(pages.clone());
    tokio::spawn(async move {
        pages.prune().await;
    });
    let remembered: Arc<dyn HttpClient> =
        Arc::new(CachedHttp::new(limited.clone(), cache.clone(), catalog_ttl));
    let refetching: Arc<dyn HttpClient> =
        Arc::new(CachedHttp::new(limited, cache.clone(), catalog_refetch));
    let patient: Arc<dyn HttpClient> =
        Arc::new(CachedHttp::new(background, cache.clone(), catalog_ttl));
    let titles = Arc::new(ResponseCache::in_database(
        database.clone(),
        "titles",
        clock.clone(),
        TITLE_CACHE_CAPACITY,
    ));
    let pruned_titles = titles.clone();
    tokio::spawn(async move {
        pruned_titles.prune().await;
    });
    let catalog = Arc::new(anilist(remembered, &plain, &clock).with_title_cache(titles.clone()));
    let fresh_catalog =
        Arc::new(anilist(refetching, &plain, &clock).with_title_cache(titles.clone()));
    let background_catalog = Arc::new(anilist(patient, &plain, &clock).with_title_cache(titles));
    let state =
        AppState::assemble_in(database, catalog, registry, clock, scene, plain, network).await?;
    state.downloader.set_output(data_dir.join("downloads"));
    let migration = MigrateNovelEntries::new(state.library.clone(), state.catalog.clone());
    tokio::spawn(async move {
        migration.execute().await;
    });
    Ok(state
        .with_fresh_catalog(fresh_catalog)
        .with_background_catalog(background_catalog)
        .with_source_sites(settings))
}

static GLOBAL: std::sync::OnceLock<AppState<AniListCatalog>> = std::sync::OnceLock::new();

pub fn global() -> Result<&'static AppState<AniListCatalog>, BridgeError> {
    GLOBAL.get().ok_or_else(BridgeError::not_ready)
}

pub async fn install(data_dir: &Path) -> Result<(), BridgeError> {
    if GLOBAL.get().is_some() {
        return Ok(());
    }
    let state = build_production(data_dir).await?;
    let _ = GLOBAL.set(state);
    if let Some(state) = GLOBAL.get() {
        warm_home(state);
    }
    Ok(())
}
