use crate::dto::cues::{CueDto, SubtitleVersionDto};
use crate::dto::embed::EmbedPlaybackDto;
use crate::dto::film_detail::{FilmDetailDto, FilmEpisodeDto, FilmProgressDto};
use crate::dto::film_profile::{FilmMakerKindDto, FilmProfileDto};
use crate::dto::films::{FilmKindDto, FilmPageDto, FilmRefDto, FilmShelfDto, FilmTargetDto};
use crate::dto::stream_extras::SubtitleDto;
use crate::error::BridgeError;
use crate::service::{film_subtitles, films};
use crate::state::global;

pub async fn films_browse(
    kind: FilmKindDto,
    shelf: FilmShelfDto,
    query: String,
    page: u32,
) -> Result<FilmPageDto, BridgeError> {
    films::browse(global()?, kind, shelf, &query, page).await
}

pub async fn films_detail(reference: FilmRefDto) -> Result<FilmDetailDto, BridgeError> {
    films::detail(global()?, reference).await
}

pub async fn films_episodes(series: u32, season: u32) -> Result<Vec<FilmEpisodeDto>, BridgeError> {
    films::episodes(global()?, series, season).await
}

pub async fn films_maker(kind: FilmMakerKindDto, id: u64) -> Result<FilmProfileDto, BridgeError> {
    films::maker(global()?, kind, id).await
}

pub async fn films_open(
    target: FilmTargetDto,
    attempt: u32,
) -> Result<EmbedPlaybackDto, BridgeError> {
    films::open(global()?, target, attempt).await
}

pub async fn films_subtitles(target: FilmTargetDto) -> Result<Vec<SubtitleDto>, BridgeError> {
    film_subtitles::subtitles(global()?, target).await
}

pub async fn films_subtitle_versions(
    target: FilmTargetDto,
    language: String,
    shown: Vec<CueDto>,
) -> Result<Vec<SubtitleVersionDto>, BridgeError> {
    film_subtitles::versions(global()?, target, &language, &shown).await
}

pub async fn films_save_progress(progress: FilmProgressDto) -> Result<(), BridgeError> {
    films::save_progress(global()?, progress).await
}

pub async fn films_progress_of(reference: FilmRefDto) -> Result<Vec<FilmProgressDto>, BridgeError> {
    films::progress_of(global()?, reference).await
}

pub async fn films_waiting() -> Result<Vec<FilmProgressDto>, BridgeError> {
    films::waiting(global()?).await
}

pub async fn films_forget(reference: FilmRefDto) -> Result<(), BridgeError> {
    films::forget(global()?, reference).await
}

pub async fn films_history() -> Result<Vec<FilmProgressDto>, BridgeError> {
    films::history(global()?).await
}

pub async fn films_remove(target: FilmTargetDto) -> Result<(), BridgeError> {
    films::remove(global()?, target).await
}

pub async fn films_clear_history() -> Result<(), BridgeError> {
    films::clear_history(global()?).await
}
