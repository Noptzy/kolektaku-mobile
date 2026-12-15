use crate::dto::sources::{SourcePingDto, SourceStatusDto};
use crate::error::BridgeError;
use crate::service::{logos, sources};
use crate::state::global;

pub async fn sources_status() -> Result<Vec<SourceStatusDto>, BridgeError> {
    Ok(sources::status(global()?))
}

pub async fn ping_source(id: String) -> Result<SourcePingDto, BridgeError> {
    sources::ping(global()?, &id).await
}

pub async fn set_source_enabled(id: String, enabled: bool) -> Result<(), BridgeError> {
    sources::set_enabled(global()?, &id, enabled).await;
    Ok(())
}

pub async fn source_logo(id: String) -> Result<Option<String>, BridgeError> {
    Ok(logos::source_logo(global()?, &id).await)
}
