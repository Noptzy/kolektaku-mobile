#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmStatus {
    Planned,
    InProduction,
    Released,
    Running,
    Ended,
    Cancelled,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmCountry {
    pub code: String,
    pub name: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct UpcomingEpisode {
    pub season: u32,
    pub number: u32,
    pub air_day: i64,
}

#[derive(Debug, Clone, Default, PartialEq, Eq)]
pub struct FilmFacts {
    pub status: Option<FilmStatus>,
    pub first_day: Option<i64>,
    pub last_day: Option<i64>,
    pub makers: Vec<String>,
    pub networks: Vec<String>,
    pub studios: Vec<String>,
    pub countries: Vec<FilmCountry>,
    pub language: Option<String>,
    pub age_rating: Option<String>,
    pub episode_count: Option<u32>,
    pub upcoming: Option<UpcomingEpisode>,
    pub crew: Vec<CrewMember>,
    pub firms: Vec<FilmFirm>,
    pub cost: Option<u64>,
    pub gross: Option<u64>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CrewMember {
    pub id: u64,
    pub name: String,
    pub jobs: Vec<String>,
    pub photo_url: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmFirm {
    pub id: u64,
    pub name: String,
    pub logo_url: Option<String>,
    pub is_network: bool,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct CastMember {
    pub id: u64,
    pub name: String,
    pub character: Option<String>,
    pub photo_url: Option<String>,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn facts_start_unknown() {
        let facts = FilmFacts::default();
        assert!(facts.status.is_none() && facts.makers.is_empty() && facts.upcoming.is_none());
    }
}
