use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct EpisodeInfo {
    pub number: f64,
    pub title: String,
    pub thumbnail_url: Option<String>,
    pub overview: Option<String>,
    pub minutes: Option<u32>,
    pub air_day: Option<i64>,
    pub score: Option<f64>,
}

impl EpisodeInfo {
    pub fn new(number: f64, title: impl Into<String>) -> Self {
        Self {
            number,
            title: title.into(),
            thumbnail_url: None,
            overview: None,
            minutes: None,
            air_day: None,
            score: None,
        }
    }

    pub fn fill_from(&mut self, other: EpisodeInfo) {
        if self.title.trim().is_empty() {
            self.title = other.title;
        }
        self.thumbnail_url = self.thumbnail_url.take().or(other.thumbnail_url);
        self.overview = self.overview.take().or(other.overview);
        self.minutes = self.minutes.or(other.minutes);
        self.air_day = self.air_day.or(other.air_day);
        self.score = self.score.or(other.score);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_new_episode_has_no_thumbnail() {
        let episode = EpisodeInfo::new(5.0, "Cruelty");
        assert_eq!(episode.number, 5.0);
        assert_eq!(episode.title, "Cruelty");
        assert_eq!(episode.thumbnail_url, None);
    }

    #[test]
    fn gaps_are_filled_and_known_facts_stay() {
        let mut episode = EpisodeInfo::new(1.0, "Mine");
        episode.score = Some(9.0);
        let mut other = EpisodeInfo::new(1.0, "Theirs");
        other.score = Some(5.0);
        other.minutes = Some(24);
        other.air_day = Some(19_000);
        other.overview = Some("Cerita".into());
        episode.fill_from(other);
        assert_eq!(episode.title, "Mine");
        assert_eq!(episode.score, Some(9.0));
        assert_eq!(episode.minutes, Some(24));
        assert_eq!(episode.air_day, Some(19_000));
        assert_eq!(episode.overview.as_deref(), Some("Cerita"));
    }
}
