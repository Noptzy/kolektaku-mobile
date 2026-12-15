use application::catalog::{HomePart, HomeSection};
use application::ports::{HomeSnapshots, StoredHome};
use domain::error::StorageError;
use domain::media::MediaKind;
use rusqlite::{Connection, OptionalExtension, params};

use super::database::Database;
use super::home_seed::adopt_home_feed;
use super::rows::encode;

pub struct SqliteHomeSnapshots {
    database: Database,
}

impl SqliteHomeSnapshots {
    pub fn new(database: Database) -> Self {
        Self { database }
    }

    pub async fn adopt(&self, feed: &str) -> Result<usize, StorageError> {
        adopt_home_feed(&self.database, feed).await
    }
}

fn read_row(
    connection: &Connection,
    kind: MediaKind,
    part: HomePart,
) -> rusqlite::Result<Option<StoredHome>> {
    let row: Option<(String, i64)> = connection
        .query_row(
            "SELECT payload, fetched_at FROM home_snapshot WHERE kind = ?1 AND part = ?2",
            params![kind.as_str(), part.as_str()],
            |row| Ok((row.get(0)?, row.get(1)?)),
        )
        .optional()?;
    Ok(row.and_then(|(payload, fetched_at)| {
        let sections: Vec<HomeSection> = serde_json::from_str(&payload).ok()?;
        Some(StoredHome {
            sections,
            fetched_at_secs: fetched_at.max(0) as u64,
        })
    }))
}

fn write_row(
    connection: &Connection,
    kind: MediaKind,
    part: HomePart,
    stored: &StoredHome,
) -> rusqlite::Result<()> {
    connection.execute(
        "INSERT OR REPLACE INTO home_snapshot(kind, part, payload, fetched_at) VALUES (?1, ?2, ?3, ?4)",
        params![
            kind.as_str(),
            part.as_str(),
            encode(&stored.sections)?,
            stored.fetched_at_secs as i64
        ],
    )?;
    Ok(())
}

impl HomeSnapshots for SqliteHomeSnapshots {
    async fn read(
        &self,
        kind: MediaKind,
        part: HomePart,
    ) -> Result<Option<StoredHome>, StorageError> {
        self.database
            .run(move |connection| read_row(connection, kind, part))
            .await
    }

    async fn write(
        &self,
        kind: MediaKind,
        part: HomePart,
        stored: StoredHome,
    ) -> Result<(), StorageError> {
        self.database
            .run(move |connection| write_row(connection, kind, part, &stored))
            .await
    }
}

#[cfg(test)]
mod tests;
