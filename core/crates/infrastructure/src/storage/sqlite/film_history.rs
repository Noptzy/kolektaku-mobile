use application::ports::{BoxFuture, FilmHistory};
use domain::error::StorageError;
use domain::film::{FilmKind, FilmProgress, FilmRef, FilmSpot, FilmTarget};
use rusqlite::{Row, params};

use super::database::Database;

const COLUMNS: &str =
    "kind, film_id, season, episode, title, poster_url, position, length, updated_at";

pub struct SqliteFilmHistory {
    database: Database,
}

impl SqliteFilmHistory {
    pub fn new(database: Database) -> Self {
        Self { database }
    }
}

fn read(row: &Row<'_>) -> rusqlite::Result<Option<FilmProgress>> {
    let kind: String = row.get(0)?;
    let Some(kind) = FilmKind::parse(&kind) else {
        return Ok(None);
    };
    let reference = FilmRef {
        kind,
        id: row.get::<_, i64>(1)?.max(0) as u64,
    };
    let spot = FilmSpot {
        season: row.get(2)?,
        episode: row.get(3)?,
    };
    let spot = (kind == FilmKind::Series).then_some(spot);
    let Some(target) = FilmTarget::new(reference, spot) else {
        return Ok(None);
    };
    Ok(Some(FilmProgress {
        target,
        title: row.get(4)?,
        poster_url: row.get(5)?,
        position_secs: row.get(6)?,
        length_secs: row.get(7)?,
        updated_at_secs: row.get::<_, i64>(8)?.max(0) as u64,
    }))
}

impl FilmHistory for SqliteFilmHistory {
    fn save(&self, progress: FilmProgress) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(self.database.run(move |connection| {
            let reference = progress.target.reference;
            let spot = progress.target.spot;
            connection.execute(
                "INSERT OR REPLACE INTO film_progress(kind, film_id, season, episode, title, \
                 poster_url, position, length, updated_at) \
                 VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8, ?9)",
                params![
                    reference.kind.as_str(),
                    reference.id as i64,
                    spot.map_or(0, |spot| spot.season),
                    spot.map_or(0, |spot| spot.episode),
                    progress.title,
                    progress.poster_url,
                    progress.position_secs,
                    progress.length_secs,
                    progress.updated_at_secs as i64,
                ],
            )?;
            Ok(())
        }))
    }

    fn of(&self, reference: FilmRef) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>> {
        Box::pin(self.database.run(move |connection| {
            let mut statement = connection.prepare(&format!(
                "SELECT {COLUMNS} FROM film_progress \
                 WHERE kind = ?1 AND film_id = ?2 ORDER BY updated_at DESC"
            ))?;
            let rows =
                statement.query_map(params![reference.kind.as_str(), reference.id as i64], read)?;
            rows.filter_map(Result::transpose).collect()
        }))
    }

    fn recent(&self, limit: u32) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>> {
        Box::pin(self.database.run(move |connection| {
            let mut statement = connection.prepare(&format!(
                "SELECT {COLUMNS} FROM film_progress ORDER BY updated_at DESC LIMIT ?1"
            ))?;
            let rows = statement.query_map([limit], read)?;
            rows.filter_map(Result::transpose).collect()
        }))
    }

    fn remove(&self, target: FilmTarget) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(self.database.run(move |connection| {
            connection.execute(
                "DELETE FROM film_progress \
                 WHERE kind = ?1 AND film_id = ?2 AND season = ?3 AND episode = ?4",
                params![
                    target.reference.kind.as_str(),
                    target.reference.id as i64,
                    target.spot.map_or(0, |spot| spot.season),
                    target.spot.map_or(0, |spot| spot.episode),
                ],
            )?;
            Ok(())
        }))
    }

    fn clear(&self) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(self.database.run(|connection| {
            connection.execute("DELETE FROM film_progress", [])?;
            Ok(())
        }))
    }

    fn forget(&self, reference: FilmRef) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(self.database.run(move |connection| {
            connection.execute(
                "DELETE FROM film_progress WHERE kind = ?1 AND film_id = ?2",
                params![reference.kind.as_str(), reference.id as i64],
            )?;
            Ok(())
        }))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn watched(reference: FilmRef, episode: Option<u32>, at: f64, time: u64) -> FilmProgress {
        let spot = episode.map(|episode| FilmSpot { season: 1, episode });
        FilmProgress {
            target: FilmTarget::new(reference, spot).unwrap(),
            title: "Judul".into(),
            poster_url: Some("https://img.test/a.jpg".into()),
            position_secs: at,
            length_secs: 100.0,
            updated_at_secs: time,
        }
    }

    fn history() -> SqliteFilmHistory {
        SqliteFilmHistory::new(Database::in_memory().unwrap())
    }

    #[tokio::test]
    async fn a_position_is_replaced_and_read_back() {
        let history = history();
        let first = watched(FilmRef::movie(7), None, 10.0, 1);
        let later = watched(FilmRef::movie(7), None, 55.5, 2);
        history.save(first).await.unwrap();
        history.save(later.clone()).await.unwrap();
        assert_eq!(history.of(FilmRef::movie(7)).await.unwrap(), vec![later]);
    }

    #[tokio::test]
    async fn a_movie_and_a_series_with_the_same_number_stay_apart() {
        let history = history();
        let movie = watched(FilmRef::movie(7), None, 1.0, 1);
        let second = watched(FilmRef::series(7), Some(2), 2.0, 3);
        let first = watched(FilmRef::series(7), Some(1), 3.0, 2);
        for entry in [&movie, &second, &first] {
            history.save(entry.clone()).await.unwrap();
        }
        let series = history.of(FilmRef::series(7)).await.unwrap();
        assert_eq!(series, vec![second.clone(), first]);
        assert_eq!(history.recent(1).await.unwrap(), vec![second]);
    }

    #[tokio::test]
    async fn one_episode_can_go_and_so_can_everything() {
        let history = history();
        let first = watched(FilmRef::series(7), Some(1), 1.0, 1);
        let second = watched(FilmRef::series(7), Some(2), 1.0, 2);
        for entry in [&first, &second] {
            history.save(entry.clone()).await.unwrap();
        }
        history.remove(second.target).await.unwrap();
        assert_eq!(history.recent(9).await.unwrap(), vec![first]);
        history.clear().await.unwrap();
        assert!(history.recent(9).await.unwrap().is_empty());
    }

    #[tokio::test]
    async fn a_forgotten_title_loses_all_its_episodes() {
        let history = history();
        for episode in [1, 2] {
            let entry = watched(FilmRef::series(7), Some(episode), 1.0, 1);
            history.save(entry).await.unwrap();
        }
        history.forget(FilmRef::series(7)).await.unwrap();
        assert!(history.recent(9).await.unwrap().is_empty());
    }
}
