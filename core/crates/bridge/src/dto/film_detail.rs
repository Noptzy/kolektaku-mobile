use domain::film::{FilmDetail, FilmEpisode, FilmProgress, FilmSeason, FilmTarget};

use super::credits::TrailerDto;
use super::film_facts::{CastMemberDto, FilmFactsDto, day_dto};
use super::films::{FilmCardDto, FilmTargetDto};
use super::links::ExternalLinkDto;
use crate::error::BridgeError;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmSeasonDto {
    pub number: u32,
    pub name: String,
    pub episode_count: u32,
    pub poster_url: Option<String>,
    pub year: Option<u16>,
}

impl From<&FilmSeason> for FilmSeasonDto {
    fn from(season: &FilmSeason) -> Self {
        Self {
            number: season.number,
            name: season.name.clone(),
            episode_count: season.episode_count,
            poster_url: season.poster_url.clone(),
            year: season.year,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmEpisodeDto {
    pub number: u32,
    pub title: Option<String>,
    pub thumbnail_url: Option<String>,
    pub overview: Option<String>,
    pub minutes: Option<u32>,
    pub air_day: Option<i32>,
    pub score: Option<f64>,
}

impl From<&FilmEpisode> for FilmEpisodeDto {
    fn from(episode: &FilmEpisode) -> Self {
        Self {
            number: episode.number,
            title: episode.title.clone(),
            thumbnail_url: episode.thumbnail_url.clone(),
            overview: episode.overview.clone(),
            minutes: episode.minutes,
            air_day: episode.air_day.map(day_dto),
            score: episode.score,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmDetailDto {
    pub card: FilmCardDto,
    pub original_title: Option<String>,
    pub backdrop_url: Option<String>,
    pub overview: String,
    pub genres: Vec<String>,
    pub minutes: Option<u32>,
    pub trailer: Option<TrailerDto>,
    pub seasons: Vec<FilmSeasonDto>,
    pub facts: FilmFactsDto,
    pub cast: Vec<CastMemberDto>,
    pub related: Vec<FilmCardDto>,
    pub links: Vec<ExternalLinkDto>,
}

impl From<&FilmDetail> for FilmDetailDto {
    fn from(detail: &FilmDetail) -> Self {
        Self {
            card: (&detail.card).into(),
            original_title: detail.original_title.clone(),
            backdrop_url: detail.backdrop_url.clone(),
            overview: detail.overview.clone(),
            genres: detail.genres.clone(),
            minutes: detail.minutes,
            trailer: detail.trailer.as_ref().map(Into::into),
            seasons: detail.seasons.iter().map(Into::into).collect(),
            facts: (&detail.facts).into(),
            cast: detail.cast.iter().map(Into::into).collect(),
            related: detail.related.iter().map(Into::into).collect(),
            links: detail.links.iter().map(Into::into).collect(),
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmProgressDto {
    pub target: FilmTargetDto,
    pub title: String,
    pub poster_url: Option<String>,
    pub position_secs: f64,
    pub length_secs: f64,
    pub finished: bool,
    pub updated_at_secs: u64,
}

impl From<&FilmProgress> for FilmProgressDto {
    fn from(progress: &FilmProgress) -> Self {
        Self {
            target: progress.target.into(),
            title: progress.title.clone(),
            poster_url: progress.poster_url.clone(),
            position_secs: progress.position_secs,
            length_secs: progress.length_secs,
            finished: progress.is_finished(),
            updated_at_secs: progress.updated_at_secs,
        }
    }
}

impl FilmProgressDto {
    pub(crate) fn at(self, now_secs: u64) -> Result<FilmProgress, BridgeError> {
        Ok(FilmProgress {
            target: FilmTarget::try_from(self.target)?,
            title: self.title,
            poster_url: self.poster_url,
            position_secs: self.position_secs,
            length_secs: self.length_secs,
            updated_at_secs: now_secs,
        })
    }
}

#[cfg(test)]
mod tests {
    use domain::film::{FilmCard, FilmRef};

    use super::*;

    #[test]
    fn a_detail_carries_its_seasons() {
        let mut detail = FilmDetail::new(FilmCard::new(FilmRef::series(1), "A"));
        detail.seasons.push(FilmSeason {
            number: 1,
            name: "Musim 1".into(),
            episode_count: 7,
            poster_url: None,
            year: Some(2011),
        });
        assert_eq!(FilmDetailDto::from(&detail).seasons[0].episode_count, 7);
    }

    #[test]
    fn progress_is_stamped_when_it_comes_in() {
        let inside = FilmProgress {
            target: FilmTarget::new(FilmRef::movie(1), None).unwrap(),
            title: "A".into(),
            poster_url: None,
            position_secs: 99.0,
            length_secs: 100.0,
            updated_at_secs: 5,
        };
        let dto = FilmProgressDto::from(&inside);
        assert!(dto.finished);
        assert_eq!(dto.at(5).unwrap(), inside);
    }
}
