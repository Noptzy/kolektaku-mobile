use infrastructure::storage::StoredSubtitle;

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
