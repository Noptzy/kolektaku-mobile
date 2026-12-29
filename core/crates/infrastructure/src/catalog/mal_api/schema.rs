use serde::Deserialize;

pub const DETAIL_FIELDS: &str =
    "id,synopsis,mean,start_date,end_date,average_episode_duration,studios";

#[derive(Debug, Deserialize)]
pub struct RawAnime {
    #[serde(rename = "id")]
    pub _id: u64,
    pub synopsis: Option<String>,
    pub mean: Option<f32>,
    pub start_date: Option<String>,
    pub end_date: Option<String>,
    pub average_episode_duration: Option<u32>,
    #[serde(default)]
    pub studios: Vec<RawStudio>,
}

#[derive(Debug, Deserialize)]
pub struct RawStudio {
    pub name: String,
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    #[test]
    fn the_documented_answer_fits_the_schema() {
        let anime: RawAnime = serde_json::from_str(&fixtures::mal_api("anime.json")).unwrap();
        assert_eq!(anime.mean, Some(8.42));
        assert_eq!(anime.studios.len(), 2);
    }

    #[test]
    fn every_field_the_mapper_reads_is_asked_for() {
        for field in ["synopsis", "mean", "start_date", "end_date", "studios"] {
            assert!(DETAIL_FIELDS.split(',').any(|asked| asked == field));
        }
    }
}
