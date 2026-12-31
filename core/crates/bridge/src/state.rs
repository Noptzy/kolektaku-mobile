use std::path::Path;
use std::sync::Arc;

use application::downloads::{DownloadQueue, DownloadSettingsStore};
use application::ports::{
    AiringCalendar, AnimePlayer, Clock, FilmCatalog, FilmHistory, FilmPlayer, MetadataCatalog,
    SubtitleLibrary, TitleArtSource, TorrentEngine, TorrentIndex, TranslationHealth, Translator,
};
use application::settings::AppSettingsStore;
use application::sources::{SourceDirectory, SourceHealth, SourceSwitches};
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::config::SourceSettings;
use infrastructure::download::{EpisodeDownloader, GatedBytes};
use infrastructure::http::{DohResolver, HttpClient, NetworkGate, ReqwestClient, ResponseCache};
use infrastructure::scene::trace_moe::TraceMoeSceneSearch;
use infrastructure::sources::registry::SourceRegistry;
use infrastructure::sources::{anime_player, film_players, subtitle_library};
use infrastructure::storage::{
    Database, SqliteDetailSnapshots, SqliteDownloadLedger, SqliteFilmHistory, SqliteHighlightStore,
    SqliteHomeSnapshots, SqliteLibraryRepository, SqliteOfflineItems, SqliteSourceLinkStore,
    SqliteUpdateLedger,
};
use infrastructure::torrent::RqbitEngine;

use crate::error::BridgeError;
use crate::service::home_locks::HomeLocks;
use crate::service::search_turns::SearchTurns;

const LOGO_CACHE_CAPACITY: usize = 200;

pub struct AppState<C: MetadataCatalog> {
    pub catalog: Arc<C>,
    pub fresh_catalog: Arc<C>,
    pub background_catalog: Arc<C>,
    pub aside_catalog: Arc<C>,
    pub search_turns: Arc<SearchTurns>,
    pub home_snapshots: Arc<SqliteHomeSnapshots>,
    pub home_locks: Arc<HomeLocks>,
    pub detail_snapshots: Arc<SqliteDetailSnapshots>,
    pub source_sites: Arc<Vec<SourceSettings>>,
    pub logo_cache: Arc<ResponseCache>,
    pub registry: SourceRegistry,
    pub directory: Arc<SourceDirectory>,
    pub library: Arc<SqliteLibraryRepository>,
    pub links: Arc<SqliteSourceLinkStore>,
    pub updates: Arc<SqliteUpdateLedger>,
    pub highlights: Arc<SqliteHighlightStore>,
    pub health: Arc<SourceHealth>,
    pub switches: Arc<SourceSwitches>,
    pub settings: Arc<AppSettingsStore>,
    pub clock: Arc<dyn Clock>,
    pub scene: Arc<TraceMoeSceneSearch>,
    pub translator: Arc<dyn Translator>,
    pub translation_health: Arc<dyn TranslationHealth>,
    pub http: Arc<dyn HttpClient>,
    pub downloads: Arc<DownloadQueue<SqliteDownloadLedger>>,
    pub downloader: Arc<EpisodeDownloader>,
    pub offline_items: Arc<SqliteOfflineItems>,
    pub network: Arc<NetworkGate>,
    pub safe_names: Option<Arc<DohResolver>>,
    pub torrent_indexes: Arc<Vec<Arc<dyn TorrentIndex>>>,
    pub torrent: Arc<dyn TorrentEngine>,
    pub catalog_access: CatalogAccess,
    pub films: Arc<dyn FilmCatalog>,
    pub title_art: Arc<dyn TitleArtSource>,
    pub calendars: Vec<Arc<dyn AiringCalendar>>,
    pub film_players: Vec<Arc<dyn FilmPlayer>>,
    pub anime_player: Arc<dyn AnimePlayer>,
    pub subtitle_library: Arc<dyn SubtitleLibrary>,
    pub film_history: Arc<dyn FilmHistory>,
}

impl<C: MetadataCatalog + 'static> AppState<C> {
    pub async fn assemble(
        catalog: Arc<C>,
        registry: SourceRegistry,
        data_dir: &Path,
        clock: Arc<dyn Clock>,
        scene: Arc<TraceMoeSceneSearch>,
        http: Arc<dyn HttpClient>,
        network: Arc<NetworkGate>,
    ) -> Result<Self, BridgeError> {
        let database = open_database(data_dir).await?;
        Self::assemble_in(database, catalog, registry, clock, scene, http, network).await
    }

    pub async fn assemble_in(
        database: Database,
        catalog: Arc<C>,
        registry: SourceRegistry,
        clock: Arc<dyn Clock>,
        scene: Arc<TraceMoeSceneSearch>,
        http: Arc<dyn HttpClient>,
        network: Arc<NetworkGate>,
    ) -> Result<Self, BridgeError> {
        let library = Arc::new(SqliteLibraryRepository::new(
            database.clone(),
            clock.clone(),
        ));
        let links = Arc::new(SqliteSourceLinkStore::new(database.clone()));
        let updates = Arc::new(SqliteUpdateLedger::new(database.clone()));
        let highlights = Arc::new(SqliteHighlightStore::new(database.clone()));
        let home_snapshots = Arc::new(SqliteHomeSnapshots::new(database.clone()));
        let detail_snapshots = Arc::new(SqliteDetailSnapshots::new(database.clone()));
        let logo_cache = Arc::new(ResponseCache::in_database(
            database.clone(),
            "logos",
            clock.clone(),
            LOGO_CACHE_CAPACITY,
        ));
        let switches = SourceSwitches::load(library.as_ref()).await;
        let settings = AppSettingsStore::load(library.as_ref()).await;
        let directory =
            Arc::new(SourceDirectory::new(registry.all()).with_settings(settings.clone()));
        let health = Arc::new(SourceHealth::new(clock.clone()));
        let translation = translation_service(&database, &http, &clock);
        let offline_items = Arc::new(SqliteOfflineItems::new(database.clone()));
        let downloader = Arc::new(
            EpisodeDownloader::new(
                http.clone(),
                Arc::new(GatedBytes::new(
                    Arc::new(ReqwestClient::for_files()?),
                    network.clone(),
                )),
                translation.clone(),
                std::env::temp_dir().join("kolektaku-downloads"),
            )
            .with_offline(offline_items.clone()),
        );
        let language = settings.clone();
        let downloads = DownloadQueue::load(
            Arc::new(SqliteDownloadLedger::new(database.clone())),
            downloader.clone(),
            clock.clone(),
            DownloadSettingsStore::load(library.as_ref()).await,
            Arc::new(move || language.get().translation),
        )
        .await;
        let catalog_access = CatalogAccess::new(http.clone(), http.clone(), &[]);
        Ok(Self {
            films: catalog_access.tmdb.clone(),
            calendars: Vec::new(),
            title_art: plain_extras(&catalog_access, &http, &logo_cache),
            film_players: film_players(&http, &[]),
            anime_player: anime_player(&[]),
            subtitle_library: subtitle_library(&http, &[]),
            film_history: Arc::new(SqliteFilmHistory::new(database.clone())),
            fresh_catalog: catalog.clone(),
            background_catalog: catalog.clone(),
            aside_catalog: catalog.clone(),
            search_turns: Arc::default(),
            catalog,
            home_snapshots,
            home_locks: Arc::default(),
            detail_snapshots,
            source_sites: Arc::default(),
            logo_cache,
            registry,
            directory,
            library,
            links,
            updates,
            highlights,
            health,
            switches,
            settings,
            clock,
            scene,
            translator: translation.clone(),
            translation_health: translation,
            catalog_access,
            http,
            downloads,
            downloader,
            offline_items,
            network,
            safe_names: None,
            torrent_indexes: Arc::default(),
            torrent: Arc::new(RqbitEngine::new(
                std::env::temp_dir().join("kolektaku-torrent"),
            )),
        })
    }
}

pub use crate::production::{build_production, global, install};
use crate::production_support::{open_database, plain_extras, translation_service};
