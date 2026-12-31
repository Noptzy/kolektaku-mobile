use std::path::Path;
use std::sync::Arc;

use application::ports::Clock;
use domain::library::LibraryRepository;
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::catalog::anilist::AniListCatalog;
use infrastructure::catalog::blended::CatalogExtras;
use infrastructure::catalog::memory::CatalogMemory;
use infrastructure::http::{HttpClient, ResponseCache};
use infrastructure::storage::{Database, SqliteLibraryRepository, import_legacy};
use infrastructure::translate::google::GoogleTranslator;
use infrastructure::translate::{CACHE_CAPACITY as TRANSLATION_CACHE_CAPACITY, CachedTranslator};

use crate::error::BridgeError;
use crate::service::network_state::{OFFLINE_ON, OFFLINE_PREFERENCE};

const DATABASE_FILE: &str = "kolektaku.db";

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

pub(crate) fn anilist(
    catalog_http: Arc<dyn HttpClient>,
    pages: &Arc<dyn HttpClient>,
    clock: &Arc<dyn Clock>,
) -> AniListCatalog {
    AniListCatalog::new(catalog_http, clock.clone()).with_page_client(pages.clone())
}

pub(crate) fn plain_extras(
    access: &CatalogAccess,
    http: &Arc<dyn HttpClient>,
    cache: &Arc<ResponseCache>,
) -> Arc<CatalogExtras> {
    let (tmdb, mal) = (access.tmdb.clone(), access.mal.clone());
    let memory = CatalogMemory::new(cache.clone());
    Arc::new(CatalogExtras::new(tmdb, mal, http.clone(), memory))
}

pub(crate) async fn saved_offline_mode(database: &Database, clock: &Arc<dyn Clock>) -> bool {
    let library = SqliteLibraryRepository::new(database.clone(), clock.clone());
    let saved = library.preference(OFFLINE_PREFERENCE).await.ok().flatten();
    saved.as_deref() == Some(OFFLINE_ON)
}
