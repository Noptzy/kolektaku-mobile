use super::film_makers::{CrewMemberDto, FilmFirmDto};
use domain::film::{CastMember, FilmCountry, FilmFacts, FilmStatus, UpcomingEpisode};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmStatusDto {
    Planned,
    InProduction,
    Released,
    Running,
    Ended,
    Cancelled,
}

impl From<FilmStatus> for FilmStatusDto {
    fn from(status: FilmStatus) -> Self {
        match status {
            FilmStatus::Planned => Self::Planned,
            FilmStatus::InProduction => Self::InProduction,
            FilmStatus::Released => Self::Released,
            FilmStatus::Running => Self::Running,
            FilmStatus::Ended => Self::Ended,
            FilmStatus::Cancelled => Self::Cancelled,
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmCountryDto {
    pub code: String,
    pub name: String,
}

impl From<&FilmCountry> for FilmCountryDto {
    fn from(country: &FilmCountry) -> Self {
        Self {
            code: country.code.clone(),
            name: country.name.clone(),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpcomingEpisodeDto {
    pub season: u32,
    pub number: u32,
    pub air_day: i32,
}

impl From<&UpcomingEpisode> for UpcomingEpisodeDto {
    fn from(episode: &UpcomingEpisode) -> Self {
        Self {
            season: episode.season,
            number: episode.number,
            air_day: day_dto(episode.air_day),
        }
    }
}

pub(crate) fn day_dto(day: i64) -> i32 {
    i32::try_from(day).unwrap_or_default()
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmFactsDto {
    pub status: Option<FilmStatusDto>,
    pub first_day: Option<i32>,
    pub last_day: Option<i32>,
    pub makers: Vec<String>,
    pub networks: Vec<String>,
    pub studios: Vec<String>,
    pub countries: Vec<FilmCountryDto>,
    pub language: Option<String>,
    pub age_rating: Option<String>,
    pub episode_count: Option<u32>,
    pub upcoming: Option<UpcomingEpisodeDto>,
    pub crew: Vec<CrewMemberDto>,
    pub firms: Vec<FilmFirmDto>,
    pub cost: Option<i64>,
    pub gross: Option<i64>,
}

impl From<&FilmFacts> for FilmFactsDto {
    fn from(facts: &FilmFacts) -> Self {
        Self {
            status: facts.status.map(Into::into),
            first_day: facts.first_day.map(day_dto),
            last_day: facts.last_day.map(day_dto),
            makers: facts.makers.clone(),
            networks: facts.networks.clone(),
            studios: facts.studios.clone(),
            countries: facts.countries.iter().map(Into::into).collect(),
            language: facts.language.clone(),
            age_rating: facts.age_rating.clone(),
            episode_count: facts.episode_count,
            upcoming: facts.upcoming.as_ref().map(Into::into),
            crew: facts.crew.iter().map(Into::into).collect(),
            firms: facts.firms.iter().map(Into::into).collect(),
            cost: facts.cost.and_then(|dollars| dollars.try_into().ok()),
            gross: facts.gross.and_then(|dollars| dollars.try_into().ok()),
        }
    }
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CastMemberDto {
    pub id: u64,
    pub name: String,
    pub character: Option<String>,
    pub photo_url: Option<String>,
}

impl From<&CastMember> for CastMemberDto {
    fn from(member: &CastMember) -> Self {
        Self {
            id: member.id,
            name: member.name.clone(),
            character: member.character.clone(),
            photo_url: member.photo_url.clone(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn facts_keep_their_days_and_countries() {
        let facts = FilmFacts {
            status: Some(FilmStatus::Running),
            first_day: Some(20_000),
            countries: vec![FilmCountry {
                code: "KR".into(),
                name: "South Korea".into(),
            }],
            upcoming: Some(UpcomingEpisode {
                season: 1,
                number: 5,
                air_day: 20_028,
            }),
            ..FilmFacts::default()
        };
        let dto = FilmFactsDto::from(&facts);
        assert_eq!(dto.status, Some(FilmStatusDto::Running));
        assert_eq!(dto.first_day, Some(20_000));
        assert_eq!(dto.countries[0].code, "KR");
        assert_eq!(dto.upcoming.unwrap().air_day, 20_028);
    }
}
