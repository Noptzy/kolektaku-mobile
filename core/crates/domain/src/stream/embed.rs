use super::SubtitleTrack;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EmbedPage {
    pub html: String,
    pub allowed_hosts: Vec<String>,
    pub frame_script: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EmbedPlayback {
    pub page: EmbedPage,
    pub subtitles: Vec<SubtitleTrack>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct AnimeTarget {
    pub catalog_id: u64,
    pub episode: u32,
    pub dubbed: bool,
}

impl AnimeTarget {
    pub fn new(catalog_id: u64, episode: f64, dubbed: bool) -> Option<Self> {
        let whole = episode.fract() == 0.0 && (1.0..=100_000.0).contains(&episode);
        (catalog_id > 0 && whole).then_some(Self {
            catalog_id,
            episode: episode as u32,
            dubbed,
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn only_whole_episodes_of_a_catalog_title_can_be_targeted() {
        let target = AnimeTarget::new(154_587, 28.0, false).unwrap();
        assert_eq!((target.catalog_id, target.episode), (154_587, 28));
        for (id, episode) in [(0, 1.0), (1, 0.0), (1, 12.5), (1, -1.0), (1, f64::NAN)] {
            assert_eq!(AnimeTarget::new(id, episode, false), None);
        }
    }
}
