use application::film::{BrowseFilms, ContinueFilms, ListEpisodes};
use application::ports::MetadataCatalog;
use domain::film::{FilmKind, FilmTarget};

use crate::dto::film_detail::{FilmDetailDto, FilmEpisodeDto, FilmPlaybackDto, FilmProgressDto};
use crate::dto::films::{FilmKindDto, FilmPageDto, FilmRefDto, FilmShelfDto, FilmTargetDto};
use crate::error::BridgeError;
use crate::state::AppState;

const WAITING_FILMS: usize = 20;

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

pub async fn open<C: MetadataCatalog>(
    state: &AppState<C>,
    target: FilmTargetDto,
) -> Result<FilmPlaybackDto, BridgeError> {
    let target = FilmTarget::try_from(target)?;
    Ok((&state.film_player.open(target).await?).into())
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

pub async fn forget<C: MetadataCatalog>(
    state: &AppState<C>,
    reference: FilmRefDto,
) -> Result<(), BridgeError> {
    Ok(state.film_history.forget(reference.into()).await?)
}
