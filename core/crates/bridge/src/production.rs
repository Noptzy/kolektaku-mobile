use std::path::Path;
use std::sync::Arc;

use application::library::MigrateNovelEntries;
use application::ports::Clock;
use infrastructure::catalog::anilist::{catalog_cost, catalog_refetch, catalog_ttl};
use infrastructure::catalog::blended::BlendedCatalog;
use infrastructure::clock::SystemClock;
use infrastructure::config::{ConfigLoader, FileConfigStore, merge};
use infrastructure::http::{
    CachedHttp, DohResolver, GatedClient, HttpClient, Lane, LanedClient, NetworkGate,
    RateLimitSettings, RateLimitedClient, ReqwestClient, ResponseCache, SystemPause,
};
use infrastructure::scene::trace_moe::TraceMoeSceneSearch;
use infrastructure::sources::registry::{SourceEnv, SourceRegistry, all_defaults};
use infrastructure::sources::{
    anime_player, doh_hosts, film_defaults, film_players, share_page_cache, subtitle_library,
    torrent_defaults, torrent_indexes,
};
use infrastructure::torrent::RqbitEngine;

use crate::error::BridgeError;
use crate::production_catalog::CatalogKit;
use crate::production_support::{anilist, open_database, saved_offline_mode};
use crate::service::home_warmup::warm_home;
use crate::state::AppState;
use infrastructure::config::HOME_SEED;
use infrastructure::storage::plant_home_seed;

const CACHE_CAPACITY: usize = 400;
const PAGE_CACHE_CAPACITY: usize = 600;
const TITLE_CACHE_CAPACITY: usize = 3_000;

const RELEASE_CONFIG_URL: &str =
    "https://github.com/Noptzy/kolektaku-mobile/releases/latest/download/config.json";

pub async fn build_production(data_dir: &Path) -> Result<AppState<BlendedCatalog>, BridgeError> {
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
    let in_lane =
        |lane| -> Arc<dyn HttpClient> { Arc::new(LanedClient::new(rate_limited.clone(), lane)) };
    let (aside, background) = (in_lane(Lane::Aside), in_lane(Lane::Background));
    let database = open_database(data_dir).await?;
    let _ = plant_home_seed(&database, HOME_SEED).await;
    network.set_offline(saved_offline_mode(&database, &clock).await);
    let store = Arc::new(FileConfigStore::new(data_dir.join("config.json")));
    let loader = Arc::new(ConfigLoader::new(plain.clone(), store, RELEASE_CONFIG_URL));
    let cached = loader.cached().await;
    let settings = merge(&all_defaults(), cached.as_ref()).settings;
    let torrent_sites = merge(&torrent_defaults(), cached.as_ref()).settings;
    let every_site: Vec<_> = settings.iter().chain(&torrent_sites).cloned().collect();
    doh.set_hosts(doh_hosts(&every_site));
    let embeds = merge(&film_defaults(), cached.as_ref()).settings;
    let films = film_players(&plain, &embeds);
    let subtitles = subtitle_library(&plain, &embeds);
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
    let yielding: Arc<dyn HttpClient> =
        Arc::new(CachedHttp::new(aside, cache.clone(), catalog_ttl));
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
    let kit = CatalogKit::assemble(&database, &plain, &clock, cached.as_ref()).await;
    let base = |http| anilist(http, &plain, &clock).with_title_cache(titles.clone());
    let anime_calendar = Arc::new(base(remembered.clone()));
    let catalog = Arc::new(kit.blend(base(remembered)));
    let fresh_catalog = Arc::new(kit.blend_refreshing(base(refetching)));
    let background_catalog = Arc::new(kit.blend(base(patient)));
    let aside_catalog = Arc::new(kit.blend(base(yielding)));
    let torrents = torrent_indexes(&plain, &torrent_sites);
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
        .with_aside_catalog(aside_catalog)
        .with_catalog_access(kit.access)
        .with_calendars(vec![anime_calendar, kit.stored.clone()])
        .with_catalog_extras(kit.stored)
        .with_embed_players(films, anime_player(&embeds), subtitles)
        .with_source_sites(every_site)
        .with_safe_names(doh)
        .with_torrent(
            torrents,
            Arc::new(RqbitEngine::new(data_dir.join("torrent"))),
        ))
}

static GLOBAL: std::sync::OnceLock<AppState<BlendedCatalog>> = std::sync::OnceLock::new();

pub fn global() -> Result<&'static AppState<BlendedCatalog>, BridgeError> {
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
