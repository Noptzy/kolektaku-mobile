use domain::film::{FilmCountry, FilmFacts, FilmFirm, FilmStatus, UpcomingEpisode};
use serde::Deserialize;

use super::makers::{RawCrew, RawFirm, crew_of, directors_of, firms_of};
use super::ratings::{RawRatings, age_rating_of};
use crate::catalog::day::{day_number, since_epoch};
use crate::catalog::tmdb::title::written;

const MOST_STUDIOS: usize = 3;

#[derive(Debug, Default, Deserialize)]
pub struct RawFacts {
    pub status: Option<String>,
    #[serde(alias = "first_air_date")]
    pub release_date: Option<String>,
    pub last_air_date: Option<String>,
    #[serde(default)]
    pub created_by: Vec<RawCrew>,
    #[serde(default)]
    pub networks: Vec<RawFirm>,
    #[serde(default)]
    pub production_companies: Vec<RawFirm>,
    #[serde(default)]
    pub production_countries: Vec<RawCountry>,
    pub original_language: Option<String>,
    pub number_of_episodes: Option<u32>,
    pub next_episode_to_air: Option<RawNext>,
    #[serde(alias = "content_ratings")]
    pub release_dates: Option<RawRatings>,
    pub budget: Option<u64>,
    pub revenue: Option<u64>,
}

#[derive(Debug, Deserialize)]
pub struct RawCountry {
    pub iso_3166_1: String,
    pub name: Option<String>,
}

#[derive(Debug, Deserialize)]
pub struct RawNext {
    pub season_number: u32,
    pub episode_number: u32,
    pub air_date: Option<String>,
}

pub fn unix_day(date: Option<&str>) -> Option<i64> {
    day_number(date?).map(since_epoch)
}

fn status_of(status: &str) -> Option<FilmStatus> {
    Some(match status {
        "Rumored" | "Planned" => FilmStatus::Planned,
        "In Production" | "Post Production" | "Pilot" => FilmStatus::InProduction,
        "Released" => FilmStatus::Released,
        "Returning Series" => FilmStatus::Running,
        "Ended" => FilmStatus::Ended,
        "Canceled" => FilmStatus::Cancelled,
        _ => return None,
    })
}

fn names(raw: impl Iterator<Item = Option<String>>) -> Vec<String> {
    raw.filter_map(written).collect()
}

fn country(raw: RawCountry) -> FilmCountry {
    let name = written(raw.name).unwrap_or_else(|| raw.iso_3166_1.clone());
    FilmCountry {
        code: raw.iso_3166_1,
        name,
    }
}

fn upcoming(raw: RawNext) -> Option<UpcomingEpisode> {
    Some(UpcomingEpisode {
        season: raw.season_number,
        number: raw.episode_number,
        air_day: unix_day(raw.air_date.as_deref())?,
    })
}

pub fn map_facts(raw: RawFacts, crew: Vec<RawCrew>) -> FilmFacts {
    let mut makers = names(raw.created_by.iter().map(|one| one.name.clone()));
    if makers.is_empty() {
        makers = directors_of(&crew);
    }
    let networks = firms_of(&raw.networks, true);
    let studios = firms_of(&raw.production_companies, false);
    let named = |firms: &[FilmFirm]| firms.iter().map(|firm| firm.name.clone()).collect();
    FilmFacts {
        status: raw.status.as_deref().and_then(status_of),
        first_day: unix_day(raw.release_date.as_deref()),
        last_day: unix_day(raw.last_air_date.as_deref()),
        makers,
        networks: named(&networks),
        studios: named(&studios[..studios.len().min(MOST_STUDIOS)]),
        countries: raw.production_countries.into_iter().map(country).collect(),
        language: written(raw.original_language),
        age_rating: raw.release_dates.as_ref().and_then(age_rating_of),
        episode_count: raw.number_of_episodes.filter(|count| *count > 0),
        upcoming: raw.next_episode_to_air.and_then(upcoming),
        crew: crew_of(raw.created_by, crew),
        firms: networks.into_iter().chain(studios).collect(),
        cost: raw.budget.filter(|dollars| *dollars > 0),
        gross: raw.revenue.filter(|dollars| *dollars > 0),
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    fn read(json: &str) -> FilmFacts {
        map_facts(serde_json::from_str(json).unwrap(), Vec::new())
    }

    #[test]
    fn a_documented_series_keeps_its_facts() {
        let facts = read(&fixtures::tmdb("show.json"));
        assert_eq!(facts.status, Some(FilmStatus::Ended));
        assert_eq!(facts.first_day, Some(15_081));
        assert!(facts.last_day > facts.first_day);
        assert_eq!(facts.networks, vec!["HBO"]);
        assert_eq!(facts.makers[0], "David Benioff");
        assert_eq!(facts.countries[0].code, "GB");
        assert_eq!(facts.episode_count, Some(73));
        assert!(facts.studios.len() <= MOST_STUDIOS && facts.upcoming.is_none());
    }

    #[test]
    fn the_next_episode_needs_a_date() {
        let next = |date: &str| {
            read(&format!(
                r#"{{"next_episode_to_air":{{"season_number":2,"episode_number":5,"air_date":{date}}}}}"#
            ))
            .upcoming
        };
        assert_eq!(next(r#""1970-01-11""#).unwrap().air_day, 10);
        assert!(next("null").is_none());
    }

    #[test]
    fn money_nobody_reported_is_left_out() {
        let facts = read(r#"{"budget":190000000,"revenue":0}"#);
        assert_eq!((facts.cost, facts.gross), (Some(190_000_000), None));
    }

    #[test]
    fn an_unknown_status_stays_unknown() {
        assert_eq!(status_of("Sesuatu"), None);
        assert_eq!(status_of("Canceled"), Some(FilmStatus::Cancelled));
    }
}
