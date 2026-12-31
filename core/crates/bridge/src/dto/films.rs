use domain::film::{FilmCard, FilmKind, FilmPage, FilmRef, FilmShelf, FilmSpot, FilmTarget};

use crate::error::BridgeError;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmKindDto {
    Movie,
    Series,
}

impl From<FilmKindDto> for FilmKind {
    fn from(kind: FilmKindDto) -> Self {
        match kind {
            FilmKindDto::Movie => Self::Movie,
            FilmKindDto::Series => Self::Series,
        }
    }
}

impl From<FilmKind> for FilmKindDto {
    fn from(kind: FilmKind) -> Self {
        match kind {
            FilmKind::Movie => Self::Movie,
            FilmKind::Series => Self::Series,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum FilmShelfDto {
    Trending,
    Popular,
    TopRated,
    Newest,
}

impl From<FilmShelfDto> for FilmShelf {
    fn from(shelf: FilmShelfDto) -> Self {
        match shelf {
            FilmShelfDto::Trending => Self::Trending,
            FilmShelfDto::Popular => Self::Popular,
            FilmShelfDto::TopRated => Self::TopRated,
            FilmShelfDto::Newest => Self::Newest,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FilmRefDto {
    pub kind: FilmKindDto,
    pub id: u32,
}

impl From<FilmRefDto> for FilmRef {
    fn from(reference: FilmRefDto) -> Self {
        Self {
            kind: reference.kind.into(),
            id: u64::from(reference.id),
        }
    }
}

impl From<FilmRef> for FilmRefDto {
    fn from(reference: FilmRef) -> Self {
        Self {
            kind: reference.kind.into(),
            id: u32::try_from(reference.id).unwrap_or_default(),
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct FilmTargetDto {
    pub reference: FilmRefDto,
    pub season: u32,
    pub episode: u32,
}

impl TryFrom<FilmTargetDto> for FilmTarget {
    type Error = BridgeError;

    fn try_from(target: FilmTargetDto) -> Result<Self, BridgeError> {
        let spot = (target.reference.kind == FilmKindDto::Series).then_some(FilmSpot {
            season: target.season,
            episode: target.episode,
        });
        Self::new(target.reference.into(), spot)
            .ok_or_else(|| BridgeError::not_found("the episode is not complete"))
    }
}

impl From<FilmTarget> for FilmTargetDto {
    fn from(target: FilmTarget) -> Self {
        Self {
            reference: target.reference.into(),
            season: target.spot.map_or(0, |spot| spot.season),
            episode: target.spot.map_or(0, |spot| spot.episode),
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmCardDto {
    pub reference: FilmRefDto,
    pub title: String,
    pub poster_url: Option<String>,
    pub poster_hd_url: Option<String>,
    pub backdrop_url: Option<String>,
    pub year: Option<u16>,
    pub score: Option<f32>,
    pub overview: Option<String>,
    pub genres: Vec<String>,
}

impl From<&FilmCard> for FilmCardDto {
    fn from(card: &FilmCard) -> Self {
        Self {
            reference: card.reference.into(),
            title: card.title.clone(),
            poster_url: card.poster_url.clone(),
            poster_hd_url: card.poster_hd_url.clone(),
            backdrop_url: card.backdrop_url.clone(),
            year: card.year,
            score: card.score,
            overview: card.overview.clone(),
            genres: card.genres.clone(),
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct FilmPageDto {
    pub cards: Vec<FilmCardDto>,
    pub has_next: bool,
}

impl From<&FilmPage> for FilmPageDto {
    fn from(page: &FilmPage) -> Self {
        Self {
            cards: page.cards.iter().map(Into::into).collect(),
            has_next: page.has_next,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn target(kind: FilmKindDto, season: u32, episode: u32) -> FilmTargetDto {
        FilmTargetDto {
            reference: FilmRefDto { kind, id: 7 },
            season,
            episode,
        }
    }

    #[test]
    fn a_target_survives_the_trip_through_the_domain() {
        let episode = target(FilmKindDto::Series, 2, 5);
        let inside = FilmTarget::try_from(episode).unwrap();
        assert_eq!(FilmTargetDto::from(inside), episode);
        let movie = target(FilmKindDto::Movie, 0, 0);
        assert_eq!(FilmTarget::try_from(movie).unwrap().spot, None);
    }

    #[test]
    fn a_series_without_an_episode_is_refused() {
        assert!(FilmTarget::try_from(target(FilmKindDto::Series, 1, 0)).is_err());
    }

    #[test]
    fn a_page_keeps_its_cards_in_order() {
        let page = FilmPage {
            cards: vec![
                FilmCard::new(FilmRef::movie(1), "A"),
                FilmCard::new(FilmRef::movie(2), "B"),
            ],
            has_next: true,
        };
        let dto = FilmPageDto::from(&page);
        assert!(dto.has_next);
        assert_eq!(dto.cards[1].title, "B");
        assert_eq!(dto.cards[1].reference.id, 2);
    }
}
