use std::sync::Arc;

use application::ports::{
    AnimePlayer, FilmPlayer, MetadataCatalog, SourceProvider, TorrentEngine, TorrentIndex,
    TranslationHealth, Translator,
};
use application::sources::ResolveSources;
use domain::media::MediaKind;
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::config::SourceSettings;
use infrastructure::storage::SqliteSourceLinkStore;

use crate::state::AppState;

impl<C: MetadataCatalog + 'static> AppState<C> {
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

    pub fn with_torrent(
        mut self,
        indexes: Vec<Arc<dyn TorrentIndex>>,
        engine: Arc<dyn TorrentEngine>,
    ) -> Self {
        self.torrent_indexes = Arc::new(indexes);
        self.torrent = engine;
        self
    }

    pub fn with_embed_players(
        mut self,
        films: Vec<Arc<dyn FilmPlayer>>,
        anime: Arc<dyn AnimePlayer>,
    ) -> Self {
        self.film_players = films;
        self.anime_player = anime;
        self
    }

    pub fn with_catalog_access(mut self, access: CatalogAccess) -> Self {
        self.films = access.tmdb.clone();
        self.catalog_access = access;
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
