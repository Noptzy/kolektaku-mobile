use application::testing::FakeCatalog;
use domain::error::SourceError;

use domain::library::LibraryRepository;

use super::network_state::{OFFLINE_ON, OFFLINE_PREFERENCE, network_state, set_offline_mode};
use super::service_support::{Folder, state_with_catalog};
use crate::dto::network::NetworkStateDto;

#[tokio::test]
async fn offline_mode_is_switched_on_and_off_without_a_restart() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    let quiet = NetworkStateDto {
        offline_mode: false,
        looks_down: false,
    };
    assert_eq!(network_state(&state), quiet);
    assert!(set_offline_mode(&state, true).await.unwrap().offline_mode);
    assert!(state.network.is_offline());
    let saved = state.library.preference(OFFLINE_PREFERENCE).await.unwrap();
    assert_eq!(saved.as_deref(), Some(OFFLINE_ON));
    assert_eq!(set_offline_mode(&state, false).await.unwrap(), quiet);
}

#[tokio::test]
async fn repeated_network_failures_are_reported_as_looking_down() {
    let folder = Folder::new();
    let state = state_with_catalog(&folder, FakeCatalog::new()).await;
    for _ in 0..3 {
        state
            .network
            .record::<()>(&Err(SourceError::Network("no route".into())));
    }
    assert!(network_state(&state).looks_down);
    state.network.record::<()>(&Ok(()));
    assert!(!network_state(&state).looks_down);
}
