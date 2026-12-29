use crate::dto::catalog_keys::{CatalogKeysDto, CatalogServiceDto, KeyVerdictDto};
use crate::error::BridgeError;
use crate::service::catalog_keys;
use crate::state::global;

pub async fn catalog_keys() -> Result<CatalogKeysDto, BridgeError> {
    Ok(catalog_keys::current(global()?))
}

pub async fn save_catalog_key(
    service: CatalogServiceDto,
    key: String,
) -> Result<KeyVerdictDto, BridgeError> {
    catalog_keys::save(global()?, service, &key).await
}

pub async fn remove_catalog_key(service: CatalogServiceDto) -> Result<(), BridgeError> {
    catalog_keys::remove(global()?, service).await
}
