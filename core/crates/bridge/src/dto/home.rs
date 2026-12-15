use application::catalog::{HomePart, PartOutcome};

use crate::dto::cards::{HomeSectionDto, NoticeDto, notices_dto};

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum HomePartDto {
    Top,
    Rest,
    Latest,
}

impl From<HomePartDto> for HomePart {
    fn from(part: HomePartDto) -> Self {
        match part {
            HomePartDto::Top => Self::Top,
            HomePartDto::Rest => Self::Rest,
            HomePartDto::Latest => Self::Latest,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct HomePartOutcomeDto {
    pub sections: Vec<HomeSectionDto>,
    pub notices: Vec<NoticeDto>,
    pub fetched_at_secs: u64,
    pub fresh: bool,
}

impl From<&PartOutcome> for HomePartOutcomeDto {
    fn from(outcome: &PartOutcome) -> Self {
        Self {
            sections: outcome.sections.iter().map(Into::into).collect(),
            notices: notices_dto(&outcome.notices),
            fetched_at_secs: outcome.fetched_at_secs,
            fresh: outcome.fresh,
        }
    }
}
