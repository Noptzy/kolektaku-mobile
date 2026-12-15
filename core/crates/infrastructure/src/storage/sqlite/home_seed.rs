use domain::error::StorageError;
use rusqlite::{Connection, params};
use serde::{Deserialize, Serialize};

use super::database::{Database, failure};

#[derive(Debug, Serialize, Deserialize)]
struct SeedRow {
    kind: String,
    part: String,
    payload: String,
    fetched_at: i64,
}

fn rows_of(connection: &Connection) -> rusqlite::Result<Vec<SeedRow>> {
    let mut statement = connection
        .prepare("SELECT kind, part, payload, fetched_at FROM home_snapshot ORDER BY kind, part")?;
    let rows = statement.query_map([], |row| {
        Ok(SeedRow {
            kind: row.get(0)?,
            part: row.get(1)?,
            payload: row.get(2)?,
            fetched_at: row.get(3)?,
        })
    })?;
    rows.collect()
}

fn plant(connection: &Connection, rows: &[SeedRow]) -> rusqlite::Result<usize> {
    let stored: i64 =
        connection.query_row("SELECT COUNT(*) FROM home_snapshot", [], |row| row.get(0))?;
    if stored > 0 {
        return Ok(0);
    }
    for row in rows {
        connection.execute(
            "INSERT OR IGNORE INTO home_snapshot(kind, part, payload, fetched_at) VALUES (?1, ?2, ?3, ?4)",
            params![row.kind, row.part, row.payload, row.fetched_at],
        )?;
    }
    Ok(rows.len())
}

fn adopt_newer(connection: &Connection, rows: &[SeedRow]) -> rusqlite::Result<usize> {
    let mut adopted = 0;
    for row in rows {
        adopted += connection.execute(
            "INSERT INTO home_snapshot(kind, part, payload, fetched_at) VALUES (?1, ?2, ?3, ?4) \
             ON CONFLICT(kind, part) DO UPDATE SET payload = excluded.payload, fetched_at = excluded.fetched_at \
             WHERE excluded.fetched_at > home_snapshot.fetched_at",
            params![row.kind, row.part, row.payload, row.fetched_at],
        )?;
    }
    Ok(adopted)
}

pub async fn export_home_seed(database: &Database) -> Result<String, StorageError> {
    let rows = database.run(|connection| rows_of(connection)).await?;
    serde_json::to_string(&rows).map_err(failure)
}

pub async fn plant_home_seed(database: &Database, seed: &str) -> Result<usize, StorageError> {
    let Ok(rows) = serde_json::from_str::<Vec<SeedRow>>(seed) else {
        return Ok(0);
    };
    database
        .run(move |connection| plant(connection, &rows))
        .await
}

pub async fn adopt_home_feed(database: &Database, feed: &str) -> Result<usize, StorageError> {
    let Ok(rows) = serde_json::from_str::<Vec<SeedRow>>(feed) else {
        return Ok(0);
    };
    database
        .run(move |connection| adopt_newer(connection, &rows))
        .await
}

#[cfg(test)]
mod tests {
    use application::catalog::HomePart;
    use application::ports::{HomeSnapshots, StoredHome};
    use domain::media::MediaKind;

    use super::*;
    use crate::storage::SqliteHomeSnapshots;

    fn stored(at: u64) -> StoredHome {
        StoredHome {
            sections: Vec::new(),
            fetched_at_secs: at,
        }
    }

    #[tokio::test]
    async fn an_exported_home_is_planted_into_a_fresh_install_only() {
        let source = Database::in_memory().unwrap();
        let home = SqliteHomeSnapshots::new(source.clone());
        home.write(MediaKind::Anime, HomePart::Top, stored(1_000))
            .await
            .unwrap();
        let seed = export_home_seed(&source).await.unwrap();
        let fresh = Database::in_memory().unwrap();
        assert_eq!(plant_home_seed(&fresh, &seed).await.unwrap(), 1);
        let planted = SqliteHomeSnapshots::new(fresh.clone());
        let found = planted.read(MediaKind::Anime, HomePart::Top).await.unwrap();
        assert_eq!(found, Some(stored(1_000)));
        planted
            .write(MediaKind::Anime, HomePart::Top, stored(2_000))
            .await
            .unwrap();
        assert_eq!(plant_home_seed(&fresh, &seed).await.unwrap(), 0);
        let kept = planted.read(MediaKind::Anime, HomePart::Top).await.unwrap();
        assert_eq!(kept.unwrap().fetched_at_secs, 2_000);
    }

    #[tokio::test]
    async fn an_empty_or_broken_seed_plants_nothing() {
        let fresh = Database::in_memory().unwrap();
        assert_eq!(plant_home_seed(&fresh, "[]").await.unwrap(), 0);
        assert_eq!(plant_home_seed(&fresh, "not json").await.unwrap(), 0);
    }

    #[tokio::test]
    async fn a_feed_replaces_only_older_parts() {
        let feed_source = Database::in_memory().unwrap();
        let feed_home = SqliteHomeSnapshots::new(feed_source.clone());
        feed_home
            .write(MediaKind::Anime, HomePart::Top, stored(5_000))
            .await
            .unwrap();
        feed_home
            .write(MediaKind::Anime, HomePart::Latest, stored(5_000))
            .await
            .unwrap();
        let feed = export_home_seed(&feed_source).await.unwrap();
        let phone = Database::in_memory().unwrap();
        let home = SqliteHomeSnapshots::new(phone.clone());
        home.write(MediaKind::Anime, HomePart::Top, stored(1_000))
            .await
            .unwrap();
        home.write(MediaKind::Anime, HomePart::Latest, stored(9_000))
            .await
            .unwrap();
        assert_eq!(adopt_home_feed(&phone, &feed).await.unwrap(), 1);
        let top = home
            .read(MediaKind::Anime, HomePart::Top)
            .await
            .unwrap()
            .unwrap();
        let latest = home
            .read(MediaKind::Anime, HomePart::Latest)
            .await
            .unwrap()
            .unwrap();
        assert_eq!(
            (top.fetched_at_secs, latest.fetched_at_secs),
            (5_000, 9_000)
        );
        assert_eq!(adopt_home_feed(&phone, "oops").await.unwrap(), 0);
    }
}
