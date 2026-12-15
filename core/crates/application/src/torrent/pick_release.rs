use std::collections::HashSet;

use domain::torrent::{EpisodeSpan, ReleaseTitle, TorrentFile, TorrentRelease, VideoCodec};

use super::episode_file::episode_file;
use super::release_title::parse_release_title;

pub const MIN_SEEDERS: u32 = 5;
pub const MAX_CHOICES: usize = 5;
pub const CELLULAR_LIMIT_BYTES: u64 = 4 * 1024 * 1024 * 1024;
const SPEED_SHARE_PERCENT: u64 = 70;
const EPISODE_SECS: u64 = 24 * 60;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Decoders {
    pub h264: bool,
    pub hevc: bool,
    pub hevc_ten_bit: bool,
    pub av1: bool,
}

impl Decoders {
    pub const COMMON: Self = Self {
        h264: true,
        hevc: true,
        hevc_ten_bit: false,
        av1: false,
    };

    pub fn plays(&self, title: &ReleaseTitle) -> bool {
        match title.codec {
            None | Some(VideoCodec::H264) => self.h264 && !title.ten_bit,
            Some(VideoCodec::Hevc) => self.hevc && (!title.ten_bit || self.hevc_ten_bit),
            Some(VideoCodec::Av1) => self.av1,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct PickRules {
    pub episode: u32,
    pub decoders: Decoders,
    pub bytes_per_sec: Option<u64>,
    pub cellular: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PickedRelease {
    pub release: TorrentRelease,
    pub title: ReleaseTitle,
    pub file: Option<TorrentFile>,
    pub episode_bytes: u64,
}

fn episode_bytes(
    release: &TorrentRelease,
    title: &ReleaseTitle,
    file: Option<&TorrentFile>,
) -> u64 {
    if let Some(file) = file {
        return file.size_bytes;
    }
    match title.episodes {
        Some(EpisodeSpan::Range { first, last }) => {
            release.size_bytes / u64::from(last - first + 1)
        }
        _ => release.size_bytes,
    }
}

fn holds_episode(
    release: &TorrentRelease,
    title: &ReleaseTitle,
    episode: u32,
) -> Option<Option<TorrentFile>> {
    if !release.files.is_empty() {
        return episode_file(&release.files, episode).cloned().map(Some);
    }
    match title.episodes {
        Some(EpisodeSpan::Single(number)) if number == episode => Some(None),
        _ => None,
    }
}

fn streams_in_time(bytes: u64, rules: &PickRules) -> bool {
    let Some(speed) = rules.bytes_per_sec else {
        return true;
    };
    bytes / EPISODE_SECS <= speed * SPEED_SHARE_PERCENT / 100
}

fn pick_one(release: TorrentRelease, rules: &PickRules) -> Option<PickedRelease> {
    if !release.public || !release.has_usable_hash() {
        return None;
    }
    if release.seeders.is_some_and(|seeders| seeders < MIN_SEEDERS) {
        return None;
    }
    let title = parse_release_title(&release.title);
    if !rules.decoders.plays(&title) {
        return None;
    }
    let file = holds_episode(&release, &title, rules.episode)?;
    let bytes = episode_bytes(&release, &title, file.as_ref());
    if (rules.cellular && bytes > CELLULAR_LIMIT_BYTES) || !streams_in_time(bytes, rules) {
        return None;
    }
    Some(PickedRelease {
        release,
        title,
        file,
        episode_bytes: bytes,
    })
}

pub fn pick_releases(releases: Vec<TorrentRelease>, rules: &PickRules) -> Vec<PickedRelease> {
    let mut picked: Vec<PickedRelease> = releases
        .into_iter()
        .filter_map(|release| pick_one(release, rules))
        .collect();
    picked.sort_by(|a, b| {
        b.release
            .best
            .cmp(&a.release.best)
            .then(b.title.resolution.cmp(&a.title.resolution))
            .then(
                b.release
                    .seeders
                    .unwrap_or(0)
                    .cmp(&a.release.seeders.unwrap_or(0)),
            )
    });
    let mut seen = HashSet::new();
    picked.retain(|choice| seen.insert(choice.release.info_hash.to_ascii_lowercase()));
    picked.truncate(MAX_CHOICES);
    picked
}

#[cfg(test)]
mod tests;
