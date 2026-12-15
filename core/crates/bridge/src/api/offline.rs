use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::offline::{OfflineTitleDto, OfflineTrackDto};
use crate::error::BridgeError;
use crate::service::{offline, offline_title};
use crate::state::global;

pub async fn offline_subtitles(id: i64) -> Result<Option<Vec<OfflineTrackDto>>, BridgeError> {
    offline::stored_subtitles(global()?, id).await
}

pub async fn offline_subtitles_from_path(
    id: i64,
    path: String,
) -> Result<Vec<OfflineTrackDto>, BridgeError> {
    let file = offline::file_at(&path)?;
    offline::subtitles_from_file(global()?, id, file).await
}

pub async fn offline_subtitles_from_fd(
    id: i64,
    fd: i32,
) -> Result<Vec<OfflineTrackDto>, BridgeError> {
    let file = offline::file_of(fd)?;
    offline::subtitles_from_file(global()?, id, file).await
}

pub async fn offline_title(
    kind: MediaKindDto,
    reference: MediaRefDto,
) -> Result<Option<OfflineTitleDto>, BridgeError> {
    Ok(offline_title::stored_title(global()?, kind, &reference).await)
}
