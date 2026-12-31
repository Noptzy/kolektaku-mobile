use domain::film::{FilmMakerKind, FilmProfile, FilmWork};

use super::films::FilmCardDto;
use super::links::ExternalLinkDto;
use super::profile_facts::ProfileFactDto;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmMakerKindDto {
    Person,
    Studio,
    Network,
}

impl From<FilmMakerKindDto> for FilmMakerKind {
    fn from(kind: FilmMakerKindDto) -> Self {
        match kind {
            FilmMakerKindDto::Person => Self::Person,
            FilmMakerKindDto::Studio => Self::Studio,
            FilmMakerKindDto::Network => Self::Network,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmWorkDto {
    pub card: FilmCardDto,
    pub character: Option<String>,
    pub job: Option<String>,
}

impl From<&FilmWork> for FilmWorkDto {
    fn from(work: &FilmWork) -> Self {
        Self {
            card: (&work.card).into(),
            character: work.part.clone(),
            job: work.job.clone(),
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmProfileDto {
    pub id: u64,
    pub name: String,
    pub image_url: Option<String>,
    pub about: String,
    pub facts: Vec<ProfileFactDto>,
    pub links: Vec<ExternalLinkDto>,
    pub works: Vec<FilmWorkDto>,
}

impl From<&FilmProfile> for FilmProfileDto {
    fn from(profile: &FilmProfile) -> Self {
        Self {
            id: profile.id,
            name: profile.name.clone(),
            image_url: profile.image_url.clone(),
            about: profile.about.clone(),
            facts: profile.facts.iter().map(Into::into).collect(),
            links: profile.links.iter().map(Into::into).collect(),
            works: profile.works.iter().map(Into::into).collect(),
        }
    }
}
