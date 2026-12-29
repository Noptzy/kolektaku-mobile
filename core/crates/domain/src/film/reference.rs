use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum FilmKind {
    Movie,
    Series,
}

impl FilmKind {
    pub fn as_str(self) -> &'static str {
        match self {
            Self::Movie => "movie",
            Self::Series => "series",
        }
    }

    pub fn parse(text: &str) -> Option<Self> {
        [Self::Movie, Self::Series]
            .into_iter()
            .find(|kind| kind.as_str() == text)
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct FilmRef {
    pub kind: FilmKind,
    pub id: u64,
}

impl FilmRef {
    pub fn movie(id: u64) -> Self {
        Self {
            kind: FilmKind::Movie,
            id,
        }
    }

    pub fn series(id: u64) -> Self {
        Self {
            kind: FilmKind::Series,
            id,
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct FilmSpot {
    pub season: u32,
    pub episode: u32,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash, Serialize, Deserialize)]
pub struct FilmTarget {
    pub reference: FilmRef,
    pub spot: Option<FilmSpot>,
}

impl FilmTarget {
    pub fn new(reference: FilmRef, spot: Option<FilmSpot>) -> Option<Self> {
        let complete = match reference.kind {
            FilmKind::Movie => spot.is_none(),
            FilmKind::Series => spot.is_some_and(|spot| spot.episode > 0),
        };
        complete.then_some(Self { reference, spot })
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const SPOT: FilmSpot = FilmSpot {
        season: 1,
        episode: 2,
    };

    #[test]
    fn a_kind_is_read_back_from_its_name() {
        for kind in [FilmKind::Movie, FilmKind::Series] {
            assert_eq!(FilmKind::parse(kind.as_str()), Some(kind));
        }
        assert_eq!(FilmKind::parse("anime"), None);
    }

    #[test]
    fn a_movie_has_no_episode_and_a_series_needs_one() {
        assert!(FilmTarget::new(FilmRef::movie(1), None).is_some());
        assert!(FilmTarget::new(FilmRef::movie(1), Some(SPOT)).is_none());
        assert!(FilmTarget::new(FilmRef::series(1), Some(SPOT)).is_some());
        assert!(FilmTarget::new(FilmRef::series(1), None).is_none());
        let zero = FilmSpot {
            season: 1,
            episode: 0,
        };
        assert!(FilmTarget::new(FilmRef::series(1), Some(zero)).is_none());
    }
}
