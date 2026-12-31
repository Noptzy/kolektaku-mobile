use application::film::{BrowseFilms, ContinueFilms, ListEpisodes, OpenFilm};
use application::ports::MetadataCatalog;
use domain::film::{FilmKind, FilmTarget};

use crate::dto::embed::EmbedPlaybackDto;
use crate::dto::film_detail::{FilmDetailDto, FilmEpisodeDto, FilmProgressDto};
use crate::dto::film_profile::{FilmMakerKindDto, FilmProfileDto};
use crate::dto::films::{FilmKindDto, FilmPageDto, FilmRefDto, FilmShelfDto, FilmTargetDto};
use crate::error::BridgeError;
use crate::state::AppState;

const WAITING_FILMS: usize = 20;
const HISTORY_LENGTH: u32 = 200;

pub async fn browse<C: MetadataCatalog>(
    state: &AppState<C>,
    kind: FilmKindDto,
    shelf: FilmShelfDto,
    query: &str,
    page: u32,
) -> Result<FilmPageDto, BridgeError> {
    let found = BrowseFilms::new(state.films.clone())
        .execute(FilmKind::from(kind), shelf.into(), query, page)
        .await?;
    Ok((&found).into())
}

pub async fn detail<C: MetadataCatalog>(
    state: &AppState<C>,
    reference: FilmRefDto,
) -> Result<FilmDetailDto, BridgeError> {
    Ok((&state.films.film(reference.into()).await?).into())
}

pub async fn episodes<C: MetadataCatalog>(
    state: &AppState<C>,
    series: u32,
    season: u32,
) -> Result<Vec<FilmEpisodeDto>, BridgeError> {
    let found = ListEpisodes::new(state.films.clone(), state.clock.clone())
        .execute(u64::from(series), season)
        .await?;
    Ok(found.iter().map(Into::into).collect())
}

pub async fn maker<C: MetadataCatalog>(
    state: &AppState<C>,
    kind: FilmMakerKindDto,
    id: u64,
) -> Result<FilmProfileDto, BridgeError> {
    Ok((&state.films.maker(kind.into(), id).await?).into())
}

pub async fn open<C: MetadataCatalog>(
    state: &AppState<C>,
    target: FilmTargetDto,
    attempt: u32,
) -> Result<EmbedPlaybackDto, BridgeError> {
    let target = FilmTarget::try_from(target)?;
    let playback = OpenFilm::new(state.film_players.clone())
        .execute(target, attempt)
        .await?;
    Ok((&playback).into())
}

pub async fn save_progress<C: MetadataCatalog>(
    state: &AppState<C>,
    progress: FilmProgressDto,
) -> Result<(), BridgeError> {
    let progress = progress.at(state.clock.now_secs())?;
    Ok(state.film_history.save(progress).await?)
}

pub async fn progress_of<C: MetadataCatalog>(
    state: &AppState<C>,
    reference: FilmRefDto,
) -> Result<Vec<FilmProgressDto>, BridgeError> {
    let watched = state.film_history.of(reference.into()).await?;
    Ok(watched.iter().map(Into::into).collect())
}

pub async fn waiting<C: MetadataCatalog>(
    state: &AppState<C>,
) -> Result<Vec<FilmProgressDto>, BridgeError> {
    let found = ContinueFilms::new(state.film_history.clone())
        .execute(WAITING_FILMS)
        .await?;
    Ok(found.iter().map(Into::into).collect())
}

pub async fn history<C: MetadataCatalog>(
    state: &AppState<C>,
) -> Result<Vec<FilmProgressDto>, BridgeError> {
    let found = state.film_history.recent(HISTORY_LENGTH).await?;
    Ok(found.iter().map(Into::into).collect())
}

pub async fn remove<C: MetadataCatalog>(
    state: &AppState<C>,
    target: FilmTargetDto,
) -> Result<(), BridgeError> {
    Ok(state.film_history.remove(target.try_into()?).await?)
}

pub async fn clear_history<C: MetadataCatalog>(state: &AppState<C>) -> Result<(), BridgeError> {
    Ok(state.film_history.clear().await?)
}

pub async fn forget<C: MetadataCatalog>(
    state: &AppState<C>,
    reference: FilmRefDto,
) -> Result<(), BridgeError> {
    Ok(state.film_history.forget(reference.into()).await?)
}
