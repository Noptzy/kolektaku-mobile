use serde::{Deserialize, Serialize};

use crate::media::{MediaFormat, TitleTarget};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct ScheduledTitle {
    pub target: TitleTarget,
    pub title: String,
    pub title_english: Option<String>,
    pub cover_url: Option<String>,
    pub wide_url: Option<String>,
    pub synopsis: Option<String>,
    pub genres: Vec<String>,
    pub format: Option<MediaFormat>,
    pub score: Option<f32>,
    pub at_secs: u64,
    pub timed: bool,
    pub season: Option<u32>,
    pub episode: Option<u32>,
    pub last_episode: Option<u32>,
    pub episode_name: Option<String>,
}

impl ScheduledTitle {
    pub fn new(target: TitleTarget, title: impl Into<String>, at_secs: u64) -> Self {
        Self {
            target,
            title: title.into(),
            title_english: None,
            cover_url: None,
            wide_url: None,
            synopsis: None,
            genres: Vec::new(),
            format: None,
            score: None,
            at_secs,
            timed: false,
            season: None,
            episode: None,
            last_episode: None,
            episode_name: None,
        }
    }

    pub fn is_same_moment(&self, other: &Self) -> bool {
        self.target == other.target && self.at_secs == other.at_secs && self.season == other.season
    }

    pub fn join(&mut self, other: Self) {
        let numbers = [
            self.episode,
            self.last_episode,
            other.episode,
            other.last_episode,
        ];
        let known = || numbers.iter().flatten().copied();
        self.episode = known().min();
        self.last_episode = known().max().filter(|last| Some(*last) != self.episode);
        if self.last_episode.is_some() {
            self.episode_name = None;
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::FilmRef;

    fn episode(number: Option<u32>) -> ScheduledTitle {
        let mut title = ScheduledTitle::new(TitleTarget::Film(FilmRef::series(1)), "A", 100);
        title.episode = number;
        title.episode_name = Some("Awal".into());
        title
    }

    #[test]
    fn two_episodes_at_the_same_moment_become_one_range() {
        let mut first = episode(Some(13));
        first.join(episode(Some(12)));
        assert_eq!((first.episode, first.last_episode), (Some(12), Some(13)));
        assert_eq!(first.episode_name, None);
    }

    #[test]
    fn the_same_episode_twice_stays_a_single_one() {
        let mut first = episode(Some(4));
        first.join(episode(Some(4)));
        assert_eq!((first.episode, first.last_episode), (Some(4), None));
        assert_eq!(first.episode_name.as_deref(), Some("Awal"));
    }
}
