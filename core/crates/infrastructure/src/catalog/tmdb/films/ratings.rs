use serde::Deserialize;

use crate::catalog::tmdb::title::written;

const PREFERRED: [&str; 2] = ["ID", "US"];

#[derive(Debug, Default, Deserialize)]
pub struct RawRatings {
    #[serde(default)]
    pub results: Vec<RawRating>,
}

#[derive(Debug, Deserialize)]
pub struct RawRating {
    pub iso_3166_1: String,
    pub rating: Option<String>,
    #[serde(default)]
    pub release_dates: Vec<RawRelease>,
}

#[derive(Debug, Deserialize)]
pub struct RawRelease {
    pub certification: Option<String>,
}

fn written_rating(raw: &RawRating) -> Option<String> {
    written(raw.rating.clone()).or_else(|| {
        raw.release_dates
            .iter()
            .find_map(|release| written(release.certification.clone()))
    })
}

pub fn age_rating_of(raw: &RawRatings) -> Option<String> {
    PREFERRED.iter().find_map(|country| {
        raw.results
            .iter()
            .filter(|rating| rating.iso_3166_1 == *country)
            .find_map(written_rating)
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn rating(json: &str) -> Option<String> {
        age_rating_of(&serde_json::from_str(json).unwrap())
    }

    #[test]
    fn the_indonesian_rating_comes_before_the_american_one() {
        let both = r#"{"results":[{"iso_3166_1":"US","rating":"TV-MA"},
            {"iso_3166_1":"ID","rating":"17+"}]}"#;
        assert_eq!(rating(both).as_deref(), Some("17+"));
    }

    #[test]
    fn a_movie_keeps_its_rating_inside_its_releases() {
        let movie = r#"{"results":[{"iso_3166_1":"ID","release_dates":[{"certification":""}]},
            {"iso_3166_1":"US","release_dates":[{"certification":""},{"certification":"PG-13"}]}]}"#;
        assert_eq!(rating(movie).as_deref(), Some("PG-13"));
        assert_eq!(rating(r#"{"results":[]}"#), None);
    }
}
