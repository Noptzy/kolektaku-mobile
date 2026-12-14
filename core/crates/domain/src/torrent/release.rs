use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum VideoCodec {
    H264,
    Hevc,
    Av1,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum ReleaseOrigin {
    Bluray,
    Web,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum EpisodeSpan {
    Single(u32),
    Range { first: u32, last: u32 },
    Whole,
}

impl EpisodeSpan {
    pub fn covers(&self, episode: u32) -> bool {
        match *self {
            Self::Single(number) => number == episode,
            Self::Range { first, last } => (first..=last).contains(&episode),
            Self::Whole => true,
        }
    }

    pub fn is_batch(&self) -> bool {
        !matches!(self, Self::Single(_))
    }
}

#[derive(Debug, Clone, Default, PartialEq, Eq, Serialize, Deserialize)]
pub struct ReleaseTitle {
    pub group: Option<String>,
    pub episodes: Option<EpisodeSpan>,
    pub resolution: Option<u32>,
    pub codec: Option<VideoCodec>,
    pub ten_bit: bool,
    pub origin: Option<ReleaseOrigin>,
    pub remux: bool,
    pub dual_audio: bool,
    pub multi_subs: bool,
    pub subtitle_languages: Vec<String>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TorrentFile {
    pub path: String,
    pub size_bytes: u64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TorrentRelease {
    pub index: String,
    pub title: String,
    pub info_hash: String,
    pub size_bytes: u64,
    pub seeders: Option<u32>,
    pub trusted: bool,
    pub best: bool,
    pub dual_audio: bool,
    pub public: bool,
    pub files: Vec<TorrentFile>,
    pub trackers: Vec<String>,
}

const HEX_HASH: usize = 40;
const BASE32_HASH: usize = 32;

impl TorrentRelease {
    pub fn has_usable_hash(&self) -> bool {
        let hash = self.info_hash.trim();
        match hash.len() {
            HEX_HASH => hash.chars().all(|letter| letter.is_ascii_hexdigit()),
            BASE32_HASH => hash
                .chars()
                .all(|letter| letter.is_ascii_uppercase() || ('2'..='7').contains(&letter)),
            _ => false,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn release(hash: &str) -> TorrentRelease {
        TorrentRelease {
            index: "a".into(),
            title: "t".into(),
            info_hash: hash.into(),
            size_bytes: 1,
            seeders: Some(1),
            trusted: false,
            best: false,
            dual_audio: false,
            public: true,
            files: Vec::new(),
            trackers: Vec::new(),
        }
    }

    #[test]
    fn spans_know_which_episodes_they_hold() {
        assert!(EpisodeSpan::Single(3).covers(3));
        assert!(!EpisodeSpan::Single(3).covers(4));
        assert!(EpisodeSpan::Range { first: 1, last: 12 }.covers(12));
        assert!(EpisodeSpan::Whole.covers(99));
        assert!(EpisodeSpan::Whole.is_batch() && !EpisodeSpan::Single(1).is_batch());
    }

    #[test]
    fn only_real_info_hashes_are_usable() {
        assert!(release("c9e15763f722f23e98a29decdfae341b98d53056").has_usable_hash());
        assert!(release("MFRGGZDFMZTWQ2LKNNWG23TPOBYXE43U").has_usable_hash());
        assert!(!release("<redacted>").has_usable_hash());
        assert!(!release("").has_usable_hash());
    }
}
