use application::catalog::FindTitleArt;
use application::ports::MetadataCatalog;
use domain::media::{MediaId, TitleTarget};

use crate::dto::art::TitleArtDto;
use crate::dto::films::FilmRefDto;
use crate::error::BridgeError;
use crate::state::AppState;

async fn find<C: MetadataCatalog>(state: &AppState<C>, target: TitleTarget) -> TitleArtDto {
    FindTitleArt::new(state.title_art.clone())
        .execute(target)
        .await
        .into()
}

pub async fn of_anime<C: MetadataCatalog>(
    state: &AppState<C>,
    id: u64,
) -> Result<TitleArtDto, BridgeError> {
    let id = MediaId::new(id).ok_or_else(|| BridgeError::not_found("the title has no id"))?;
    Ok(find(state, TitleTarget::Anime(id)).await)
}

pub async fn of_film<C: MetadataCatalog>(
    state: &AppState<C>,
    reference: FilmRefDto,
) -> TitleArtDto {
    find(state, TitleTarget::Film(reference.into())).await
}
