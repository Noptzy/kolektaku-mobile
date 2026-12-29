use application::ports::MetadataCatalog;
use domain::library::LibraryRepository;
use infrastructure::catalog::access::KeyVerdict;
use infrastructure::config::{CatalogKeys, CatalogService, usable_key};

use crate::dto::catalog_keys::{CatalogKeysDto, CatalogServiceDto, KeyVerdictDto};
use crate::error::BridgeError;
use crate::state::AppState;

const SERVICES: [CatalogService; 2] = [CatalogService::Tmdb, CatalogService::Mal];

fn preference_of(service: CatalogService) -> &'static str {
    match service {
        CatalogService::Tmdb => "catalogKeyTmdb",
        CatalogService::Mal => "catalogKeyMal",
    }
}

pub async fn load_keys<L: LibraryRepository>(library: &L, keys: &CatalogKeys) {
    for service in SERVICES {
        let saved = library.preference(preference_of(service)).await;
        keys.set(service, saved.ok().flatten().as_deref());
    }
}

pub fn current<C: MetadataCatalog>(state: &AppState<C>) -> CatalogKeysDto {
    let keys = &state.catalog_access.keys;
    CatalogKeysDto {
        tmdb: keys.is_set(CatalogService::Tmdb),
        mal: keys.is_set(CatalogService::Mal),
    }
}

pub async fn save<C: MetadataCatalog>(
    state: &AppState<C>,
    service: CatalogServiceDto,
    raw: &str,
) -> Result<KeyVerdictDto, BridgeError> {
    let service = CatalogService::from(service);
    let verdict = state.catalog_access.try_key(service, raw).await;
    if verdict != KeyVerdict::Rejected {
        store(state, service, usable_key(raw)).await?;
    }
    Ok(verdict.into())
}

pub async fn remove<C: MetadataCatalog>(
    state: &AppState<C>,
    service: CatalogServiceDto,
) -> Result<(), BridgeError> {
    store(state, service.into(), None).await
}

async fn store<C: MetadataCatalog>(
    state: &AppState<C>,
    service: CatalogService,
    key: Option<String>,
) -> Result<(), BridgeError> {
    let saved = key.as_deref().unwrap_or_default();
    state
        .library
        .set_preference(preference_of(service), saved)
        .await?;
    state.catalog_access.keys.set(service, key.as_deref());
    Ok(())
}
