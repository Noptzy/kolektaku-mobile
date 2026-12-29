use domain::media::MediaDate;
use serde::{Deserialize, Serialize};

use super::schema::RawAnime;

const WRITER_NOTE: &str = "[Written by MAL Rewrite]";
const SECONDS_PER_MINUTE: u32 = 60;

#[derive(Debug, Clone, Default, PartialEq, Serialize, Deserialize)]
pub struct MalAnime {
    pub synopsis: Option<String>,
    pub score: Option<f32>,
    pub start_date: MediaDate,
    pub end_date: MediaDate,
    pub duration_minutes: Option<u32>,
    pub studios: Vec<String>,
}

fn partial_date(text: Option<String>) -> MediaDate {
    let text = text.unwrap_or_default();
    let mut parts = text.split('-');
    MediaDate {
        year: parts.next().and_then(|part| part.parse().ok()),
        month: parts.next().and_then(|part| part.parse().ok()),
        day: parts.next().and_then(|part| part.parse().ok()),
    }
}

pub fn map_anime(raw: RawAnime) -> MalAnime {
    MalAnime {
        synopsis: raw
            .synopsis
            .map(|text| text.replace(WRITER_NOTE, "").trim().to_string())
            .filter(|text| !text.is_empty()),
        score: raw.mean.filter(|mean| *mean > 0.0),
        start_date: partial_date(raw.start_date),
        end_date: partial_date(raw.end_date),
        duration_minutes: raw
            .average_episode_duration
            .map(|seconds| seconds / SECONDS_PER_MINUTE)
            .filter(|minutes| *minutes > 0),
        studios: raw.studios.into_iter().map(|studio| studio.name).collect(),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str) -> MalAnime {
        map_anime(serde_json::from_str(json).unwrap())
    }

    #[test]
    fn a_documented_anime_is_mapped_without_the_writer_note() {
        let anime = read(&fixtures::mal_api("anime.json"));
        let synopsis = anime.synopsis.unwrap();
        assert!(synopsis.starts_with("After the National Tournament"));
        assert!(!synopsis.contains("MAL Rewrite"));
        assert_eq!(anime.duration_minutes, Some(24));
        assert_eq!(anime.start_date.day, Some(6));
        assert_eq!(anime.studios, vec!["Production I.G", "Madhouse"]);
    }

    #[test]
    fn missing_values_stay_empty_and_a_short_date_keeps_what_it_has() {
        assert_eq!(read(r#"{"id":1}"#), MalAnime::default());
        let partial = read(r#"{"id":1,"start_date":"2027-04","average_episode_duration":0}"#);
        assert_eq!(partial.start_date.year, Some(2027));
        assert_eq!(partial.start_date.month, Some(4));
        assert_eq!(partial.start_date.day, None);
        assert_eq!(partial.duration_minutes, None);
    }
}
