use crate::dto::home::{HomePartDto, HomePartOutcomeDto};
use crate::dto::media::MediaKindDto;
use crate::error::BridgeError;
use crate::service::home;
use crate::state::global;

pub async fn home_stored(
    kind: MediaKindDto,
    part: HomePartDto,
) -> Result<Option<HomePartOutcomeDto>, BridgeError> {
    Ok(home::stored(global()?, kind, part).await)
}

pub async fn home_part(
    kind: MediaKindDto,
    part: HomePartDto,
    force: bool,
) -> Result<HomePartOutcomeDto, BridgeError> {
    home::refresh(global()?, kind, part, force).await
}

pub async fn home_quick_latest(kind: MediaKindDto) -> Result<HomePartOutcomeDto, BridgeError> {
    Ok(home::quick_latest(global()?, kind).await)
}
