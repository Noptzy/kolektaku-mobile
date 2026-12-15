use application::ports::MetadataCatalog;
use domain::library::LibraryRepository;

use crate::dto::network::NetworkStateDto;
use crate::error::BridgeError;
use crate::state::AppState;

pub const OFFLINE_PREFERENCE: &str = "offlineMode";
pub const OFFLINE_ON: &str = "1";
const OFFLINE_OFF: &str = "0";

pub fn network_state<C: MetadataCatalog>(state: &AppState<C>) -> NetworkStateDto {
    NetworkStateDto {
        offline_mode: state.network.is_offline(),
        looks_down: state.network.looks_down(),
    }
}

pub async fn set_offline_mode<C: MetadataCatalog>(
    state: &AppState<C>,
    on: bool,
) -> Result<NetworkStateDto, BridgeError> {
    state.network.set_offline(on);
    let value = if on { OFFLINE_ON } else { OFFLINE_OFF };
    state
        .library
        .set_preference(OFFLINE_PREFERENCE, value)
        .await?;
    Ok(network_state(state))
}
