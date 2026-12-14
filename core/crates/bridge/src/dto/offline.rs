use infrastructure::storage::{OfflineTitle, StoredSubtitle};

use super::cues::CueDto;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OfflineTrackDto {
    pub name: String,
    pub language: Option<String>,
    pub is_default: bool,
    pub cues: Vec<CueDto>,
}

impl From<&StoredSubtitle> for OfflineTrackDto {
    fn from(track: &StoredSubtitle) -> Self {
        Self {
            name: track.name.clone(),
            language: track.language.clone(),
            is_default: track.default,
            cues: track.cues.iter().map(CueDto::from).collect(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct OfflineTitleDto {
    pub title: String,
    pub synopsis: Option<String>,
    pub episodes: Option<u32>,
    pub cover: Option<Vec<u8>>,
}

impl OfflineTitleDto {
    pub fn new(info: OfflineTitle, cover: Option<Vec<u8>>) -> Self {
        Self {
            title: info.title,
            synopsis: info.synopsis,
            episodes: info.episodes,
            cover,
        }
    }
}
