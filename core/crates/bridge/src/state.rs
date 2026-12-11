use std::path::Path;
use std::sync::Arc;

use application::downloads::{DownloadQueue, DownloadSettingsStore};
use application::ports::{Clock, MetadataCatalog, SourceProvider, TranslationHealth, Translator};
use application::settings::AppSettingsStore;
use application::sources::{ResolveSources, SourceDirectory, SourceHealth, SourceSwitches};
use domain::media::MediaKind;
use infrastructure::config::SourceSettings;
use infrastructure::download::EpisodeDownloader;
use infrastructure::http::{HttpClient, ReqwestClient, ResponseCache};
use infrastructure::scene::trace_moe::TraceMoeSceneSearch;
use infrastructure::sources::registry::SourceRegistry;
use infrastructure::storage::{
    Database, SqliteDetailSnapshots, SqliteDownloadLedger, SqliteHighlightStore,
    SqliteHomeSnapshots, SqliteLibraryRepository, SqliteOfflineItems, SqliteSourceLinkStore,
    SqliteUpdateLedger,
};

use crate::error::BridgeError;
use crate::service::home_locks::HomeLocks;

const LOGO_CACHE_CAPACITY: usize = 200;

pub struct AppState<C: MetadataCatalog> {
    pub catalog: Arc<C>,
    pub fresh_catalog: Arc<C>,
    pub background_catalog: Arc<C>,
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
}

impl<C: MetadataCatalog + 'static> AppState<C> {
    pub async fn assemble(
        catalog: Arc<C>,
        registry: SourceRegistry,
        data_dir: &Path,
        clock: Arc<dyn Clock>,
        scene: Arc<TraceMoeSceneSearch>,
        http: Arc<dyn HttpClient>,
    ) -> Result<Self, BridgeError> {
        let database = open_database(data_dir).await?;
        Self::assemble_in(database, catalog, registry, clock, scene, http).await
    }

    pub async fn assemble_in(
        database: Database,
        catalog: Arc<C>,
        registry: SourceRegistry,
        clock: Arc<dyn Clock>,
        scene: Arc<TraceMoeSceneSearch>,
        http: Arc<dyn HttpClient>,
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
                Arc::new(ReqwestClient::for_files()?),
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
        Ok(Self {
            fresh_catalog: catalog.clone(),
            background_catalog: catalog.clone(),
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
            http,
            downloads,
            downloader,
            offline_items,
        })
    }

    pub fn with_translator(
        mut self,
        translator: Arc<dyn Translator>,
        health: Arc<dyn TranslationHealth>,
    ) -> Self {
        self.translator = translator;
        self.translation_health = health;
        self
    }

    pub fn with_fresh_catalog(mut self, catalog: Arc<C>) -> Self {
        self.fresh_catalog = catalog;
        self
    }

    pub fn with_source_sites(mut self, sites: Vec<SourceSettings>) -> Self {
        self.source_sites = Arc::new(sites);
        self
    }

    pub fn with_background_catalog(mut self, catalog: Arc<C>) -> Self {
        self.background_catalog = catalog;
        self
    }

    pub fn active_sources(&self, kind: MediaKind) -> Vec<Arc<dyn SourceProvider>> {
        self.registry
            .for_kind(kind)
            .into_iter()
            .filter(|source| self.switches.is_enabled(&source.info().id))
            .collect()
    }

    pub fn resolver(&self, kind: MediaKind) -> ResolveSources<SqliteSourceLinkStore> {
        ResolveSources::new(
            self.active_sources(kind),
            self.links.clone(),
            self.health.clone(),
            self.clock.clone(),
        )
        .with_settings(self.settings.clone())
    }
}

pub use crate::production::{build_production, global, install};
use crate::production::{open_database, translation_service};
