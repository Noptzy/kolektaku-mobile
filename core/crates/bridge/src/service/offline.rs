use std::fs::File;

use application::ports::MetadataCatalog;
use infrastructure::download::mkv::{SubtitleTrack, read_subtitles};
use infrastructure::storage::StoredSubtitle;

use crate::dto::offline::OfflineTrackDto;
use crate::error::{BridgeError, BridgeErrorKind};
use crate::state::AppState;

fn stored_of(track: SubtitleTrack, position: usize) -> StoredSubtitle {
    let fallback = format!("Subtitle {}", position + 1);
    StoredSubtitle {
        name: track
            .name
            .filter(|name| !name.trim().is_empty())
            .unwrap_or(fallback),
        language: track.language.filter(|code| code != "und"),
        default: track.default,
        cues: track.cues,
    }
}

fn unreadable(error: impl std::fmt::Display) -> BridgeError {
    BridgeError::new(
        BridgeErrorKind::Unsupported,
        format!("cannot read the file: {error}"),
    )
}

pub async fn stored_subtitles<C: MetadataCatalog>(
    state: &AppState<C>,
    id: i64,
) -> Result<Option<Vec<OfflineTrackDto>>, BridgeError> {
    let tracks = state.offline_items.subtitles(id).await?;
    Ok(tracks.map(|tracks| tracks.iter().map(Into::into).collect()))
}

pub async fn subtitles_from_file<C: MetadataCatalog>(
    state: &AppState<C>,
    id: i64,
    file: File,
) -> Result<Vec<OfflineTrackDto>, BridgeError> {
    let read = tokio::task::spawn_blocking(move || read_subtitles(file))
        .await
        .map_err(unreadable)?
        .map_err(unreadable)?;
    let tracks: Vec<StoredSubtitle> = read
        .into_iter()
        .enumerate()
        .map(|(position, track)| stored_of(track, position))
        .collect();
    state
        .offline_items
        .save_subtitles(id, tracks.clone())
        .await?;
    Ok(tracks.iter().map(Into::into).collect())
}

pub fn file_at(path: &str) -> Result<File, BridgeError> {
    File::open(path).map_err(|error| BridgeError::not_found(error.to_string()))
}

#[cfg(unix)]
pub fn file_of(fd: i32) -> Result<File, BridgeError> {
    use std::os::fd::FromRawFd;
    if fd < 0 {
        return Err(BridgeError::not_found("the file is gone"));
    }
    Ok(unsafe { File::from_raw_fd(fd) })
}

#[cfg(not(unix))]
pub fn file_of(_fd: i32) -> Result<File, BridgeError> {
    Err(BridgeError::new(
        BridgeErrorKind::Unsupported,
        "file descriptors need Android",
    ))
}
