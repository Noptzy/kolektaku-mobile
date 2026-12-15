use application::ports::{TorrentPlayback, TorrentStatus};
use application::torrent::{Decoders, PickedRelease};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct DecodersDto {
    pub h264: bool,
    pub hevc: bool,
    pub hevc_ten_bit: bool,
    pub av1: bool,
}

impl From<DecodersDto> for Decoders {
    fn from(dto: DecodersDto) -> Self {
        Self {
            h264: dto.h264,
            hevc: dto.hevc,
            hevc_ten_bit: dto.hevc_ten_bit,
            av1: dto.av1,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentChoiceDto {
    pub index: String,
    pub title: String,
    pub info_hash: String,
    pub episode_bytes: u64,
    pub seeders: Option<u32>,
    pub resolution: Option<u32>,
    pub best: bool,
    pub dual_audio: bool,
    pub file_path: Option<String>,
    pub trackers: Vec<String>,
}

impl From<&PickedRelease> for TorrentChoiceDto {
    fn from(picked: &PickedRelease) -> Self {
        Self {
            index: picked.release.index.clone(),
            title: picked.release.title.clone(),
            info_hash: picked.release.info_hash.clone(),
            episode_bytes: picked.episode_bytes,
            seeders: picked.release.seeders,
            resolution: picked.title.resolution,
            best: picked.release.best,
            dual_audio: picked.release.dual_audio || picked.title.dual_audio,
            file_path: picked.file.as_ref().map(|file| file.path.clone()),
            trackers: picked.release.trackers.clone(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentTrackDto {
    pub index: u32,
    pub name: String,
    pub language: Option<String>,
    pub dialogue: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TorrentPlaybackDto {
    pub url: String,
    pub file_name: String,
    pub size_bytes: u64,
    pub tracks: Vec<TorrentTrackDto>,
}

impl From<TorrentPlayback> for TorrentPlaybackDto {
    fn from(playback: TorrentPlayback) -> Self {
        Self {
            url: playback.url,
            file_name: playback.file_name,
            size_bytes: playback.size_bytes,
            tracks: playback
                .tracks
                .into_iter()
                .enumerate()
                .map(|(index, track)| TorrentTrackDto {
                    index: index as u32,
                    name: track.name,
                    language: track.language,
                    dialogue: track.dialogue,
                })
                .collect(),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TorrentStatusDto {
    pub peers: u32,
    pub bytes_per_sec: u64,
    pub downloaded_bytes: u64,
    pub uploaded_bytes: u64,
}

impl From<TorrentStatus> for TorrentStatusDto {
    fn from(status: TorrentStatus) -> Self {
        Self {
            peers: status.peers,
            bytes_per_sec: status.bytes_per_sec,
            downloaded_bytes: status.downloaded_bytes,
            uploaded_bytes: status.uploaded_bytes,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct TorrentSettingsDto {
    pub enabled: bool,
    pub cache_mb: u32,
}
