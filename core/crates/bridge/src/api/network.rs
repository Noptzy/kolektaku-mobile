use crate::dto::network::NetworkStateDto;
use crate::error::BridgeError;
use crate::service::network_state;
use crate::state::global;

pub async fn network_state() -> Result<NetworkStateDto, BridgeError> {
    Ok(network_state::network_state(global()?))
}

pub async fn set_offline_mode(enabled: bool) -> Result<NetworkStateDto, BridgeError> {
    network_state::set_offline_mode(global()?, enabled).await
}
