use domain::media::EpisodeInfo;
use serde_json::Value;

use crate::catalog::day::{day_number, since_epoch};

fn text<'a>(entry: &'a Value, key: &str) -> Option<&'a str> {
    let found = entry.get(key)?.as_str()?.trim();
    (!found.is_empty()).then_some(found)
}

fn minutes_of(entry: &Value) -> Option<u32> {
    ["runtime", "length"]
        .iter()
        .filter_map(|key| entry.get(key)?.as_u64())
        .find(|minutes| *minutes > 0)
        .and_then(|minutes| u32::try_from(minutes).ok())
}

fn score_of(entry: &Value) -> Option<f64> {
    let score: f64 = text(entry, "rating")?.parse().ok()?;
    (score > 0.0 && score <= 10.0).then_some(score)
}

pub fn add_facts(episode: &mut EpisodeInfo, entry: &Value) {
    episode.overview = text(entry, "overview").map(|words| words.replace('`', "'"));
    episode.minutes = minutes_of(entry);
    episode.air_day = text(entry, "airDate").and_then(day_number).map(since_epoch);
    episode.score = score_of(entry);
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use super::*;

    fn read(entry: Value) -> EpisodeInfo {
        let mut episode = EpisodeInfo::new(1.0, "Awal");
        add_facts(&mut episode, &entry);
        episode
    }

    #[test]
    fn a_real_answer_gives_every_fact() {
        let body = include_str!("../../../fixtures/anizip/titled-mappings.json");
        let root: Value = serde_json::from_str(body).unwrap();
        let episode = read(root["episodes"]["1"].clone());
        assert!(episode.overview.unwrap().starts_with("Frieren, Fern"));
        assert_eq!(episode.minutes, Some(24));
        assert_eq!(episode.air_day, Some(20_469));
        assert_eq!(episode.score, Some(8.48));
    }

    #[test]
    fn missing_or_senseless_facts_stay_empty() {
        let nothing = EpisodeInfo::new(1.0, "Awal");
        assert_eq!(read(json!({})), nothing);
        assert_eq!(
            read(json!({"overview": " ", "runtime": 0, "airDate": "", "rating": "0"})),
            nothing
        );
        assert_eq!(read(json!({"rating": "baik"})).score, None);
    }

    #[test]
    fn the_length_stands_in_for_a_missing_runtime() {
        assert_eq!(read(json!({"length": 25})).minutes, Some(25));
    }
}
