use std::sync::Arc;

use domain::error::SourceError;
use domain::film::FilmEpisode;

use crate::ports::{Clock, FilmCatalog};

const DAY_SECS: u64 = 86_400;

pub struct ListEpisodes {
    catalog: Arc<dyn FilmCatalog>,
    clock: Arc<dyn Clock>,
}

impl ListEpisodes {
    pub fn new(catalog: Arc<dyn FilmCatalog>, clock: Arc<dyn Clock>) -> Self {
        Self { catalog, clock }
    }

    pub async fn execute(&self, series: u64, season: u32) -> Result<Vec<FilmEpisode>, SourceError> {
        let today = (self.clock.now_secs() / DAY_SECS) as i64;
        let mut episodes = self.catalog.episodes(series, season).await?;
        episodes.retain(|episode| episode.air_day.is_none_or(|day| day <= today));
        Ok(episodes)
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::fakes::FakeFilms;
    use crate::testing::FakeClock;

    fn episode(number: u32, air_day: Option<i64>) -> FilmEpisode {
        FilmEpisode {
            number,
            title: None,
            thumbnail_url: None,
            air_day,
            overview: None,
            minutes: None,
            score: None,
        }
    }

    #[tokio::test]
    async fn episodes_that_have_not_aired_are_left_out() {
        let films = FakeFilms::with_episodes(vec![
            episode(1, Some(9)),
            episode(2, Some(10)),
            episode(3, Some(11)),
            episode(4, None),
        ]);
        let clock = Arc::new(FakeClock::at(10 * DAY_SECS + 5));
        let found = ListEpisodes::new(Arc::new(films), clock)
            .execute(1396, 1)
            .await
            .unwrap();
        let numbers: Vec<u32> = found.iter().map(|episode| episode.number).collect();
        assert_eq!(numbers, vec![1, 2, 4]);
    }
}
