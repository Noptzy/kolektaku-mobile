use crate::dto::art::TitleArtDto;
use crate::dto::films::FilmRefDto;
use crate::error::BridgeError;
use crate::service::art;
use crate::state::global;

pub async fn art_of_anime(id: u64) -> Result<TitleArtDto, BridgeError> {
    art::of_anime(global()?, id).await
}

pub async fn art_of_film(reference: FilmRefDto) -> Result<TitleArtDto, BridgeError> {
    Ok(art::of_film(global()?, reference).await)
}
