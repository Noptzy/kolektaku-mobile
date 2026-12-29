use std::sync::Arc;

use domain::error::StorageError;
use domain::film::{FilmProgress, FilmRef};

use crate::ports::FilmHistory;

const LOOKED_AT: u32 = 120;

pub struct ContinueFilms {
    history: Arc<dyn FilmHistory>,
}

impl ContinueFilms {
    pub fn new(history: Arc<dyn FilmHistory>) -> Self {
        Self { history }
    }

    pub async fn execute(&self, limit: usize) -> Result<Vec<FilmProgress>, StorageError> {
        let mut seen: Vec<FilmRef> = Vec::new();
        let mut waiting = Vec::new();
        for progress in self.history.recent(LOOKED_AT).await? {
            let reference = progress.target.reference;
            if seen.contains(&reference) {
                continue;
            }
            seen.push(reference);
            if progress.target.spot.is_some() || !progress.is_finished() {
                waiting.push(progress);
            }
        }
        waiting.truncate(limit);
        Ok(waiting)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::fakes::{FakeHistory, watched};

    #[tokio::test]
    async fn each_title_appears_once_with_its_latest_episode() {
        let history = FakeHistory::with(vec![
            watched(FilmRef::series(1), Some((1, 3)), 0.5),
            watched(FilmRef::movie(1), None, 0.2),
            watched(FilmRef::series(1), Some((1, 2)), 1.0),
        ]);
        let found = ContinueFilms::new(Arc::new(history))
            .execute(10)
            .await
            .unwrap();
        assert_eq!(found.len(), 2);
        assert_eq!(found[0].target.spot.unwrap().episode, 3);
        assert_eq!(found[1].target.reference, FilmRef::movie(1));
    }

    #[tokio::test]
    async fn a_finished_movie_is_gone_but_a_series_can_go_on() {
        let history = FakeHistory::with(vec![
            watched(FilmRef::movie(1), None, 1.0),
            watched(FilmRef::series(2), Some((1, 1)), 1.0),
        ]);
        let found = ContinueFilms::new(Arc::new(history))
            .execute(10)
            .await
            .unwrap();
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].target.reference, FilmRef::series(2));
    }

    #[tokio::test]
    async fn the_list_is_kept_short() {
        let many = (1..9).map(|id| watched(FilmRef::movie(id), None, 0.1));
        let history = FakeHistory::with(many.collect());
        let found = ContinueFilms::new(Arc::new(history)).execute(3).await;
        assert_eq!(found.unwrap().len(), 3);
    }
}
