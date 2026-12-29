use super::FilmTarget;

const FINISHED_SHARE: f64 = 0.92;

#[derive(Debug, Clone, PartialEq)]
pub struct FilmProgress {
    pub target: FilmTarget,
    pub title: String,
    pub poster_url: Option<String>,
    pub position_secs: f64,
    pub length_secs: f64,
    pub updated_at_secs: u64,
}

impl FilmProgress {
    pub fn is_finished(&self) -> bool {
        self.length_secs > 0.0 && self.position_secs / self.length_secs >= FINISHED_SHARE
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::FilmRef;

    fn at(position_secs: f64, length_secs: f64) -> FilmProgress {
        FilmProgress {
            target: FilmTarget::new(FilmRef::movie(1), None).unwrap(),
            title: "Dune".into(),
            poster_url: None,
            position_secs,
            length_secs,
            updated_at_secs: 0,
        }
    }

    #[test]
    fn a_film_is_finished_once_only_the_credits_are_left() {
        assert!(at(9_300.0, 9_948.0).is_finished());
        assert!(!at(5_000.0, 9_948.0).is_finished());
        assert!(!at(5_000.0, 0.0).is_finished());
    }
}
