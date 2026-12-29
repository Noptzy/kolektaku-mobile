use application::detail::{MediaView, UnitsView};
use application::ports::{DetailSnapshots, StoredView};
use domain::error::StorageError;
use domain::media::{MediaKind, MediaRef};
use rusqlite::{Connection, OptionalExtension, params};

use super::database::Database;
use super::rows::{encode, media_key};

pub struct SqliteDetailSnapshots {
    database: Database,
}

impl SqliteDetailSnapshots {
    pub fn new(database: Database) -> Self {
        Self { database }
    }

    pub async fn forget_before(&self, oldest_secs: u64) -> Result<usize, StorageError> {
        self.database
            .run(move |connection| {
                connection.execute(
                    "DELETE FROM detail_snapshot WHERE fetched_at < ?1",
                    [oldest_secs as i64],
                )
            })
            .await
    }
}

fn read_view(
    connection: &Connection,
    kind: MediaKind,
    media: &MediaRef,
) -> rusqlite::Result<Option<StoredView>> {
    let row: Option<(String, i64)> = connection
        .query_row(
            "SELECT view, fetched_at FROM detail_snapshot WHERE kind = ?1 AND media_key = ?2",
            params![kind.as_str(), media_key(media)?],
            |row| Ok((row.get(0)?, row.get(1)?)),
        )
        .optional()?;
    Ok(row.and_then(|(text, fetched_at)| {
        let view: MediaView = serde_json::from_str(&text).ok()?;
        Some(StoredView {
            view,
            fetched_at_secs: fetched_at.max(0) as u64,
        })
    }))
}

fn write_view(
    connection: &Connection,
    kind: MediaKind,
    media: &MediaRef,
    stored: &StoredView,
) -> rusqlite::Result<()> {
    connection.execute(
        "INSERT OR REPLACE INTO detail_snapshot(kind, media_key, view, fetched_at) VALUES (?1, ?2, ?3, ?4)",
        params![
            kind.as_str(),
            media_key(media)?,
            encode(&stored.view)?,
            stored.fetched_at_secs as i64
        ],
    )?;
    Ok(())
}

fn read_units(connection: &Connection, media: &MediaRef) -> rusqlite::Result<Option<UnitsView>> {
    let text: Option<String> = connection
        .query_row(
            "SELECT units FROM units_snapshot WHERE media_key = ?1",
            [media_key(media)?],
            |row| row.get(0),
        )
        .optional()?;
    Ok(text.and_then(|text| serde_json::from_str(&text).ok()))
}

fn write_units(
    connection: &Connection,
    media: &MediaRef,
    units: &UnitsView,
) -> rusqlite::Result<()> {
    connection.execute(
        "INSERT OR REPLACE INTO units_snapshot(media_key, units) VALUES (?1, ?2)",
        params![media_key(media)?, encode(units)?],
    )?;
    Ok(())
}

impl DetailSnapshots for SqliteDetailSnapshots {
    async fn read_view(
        &self,
        kind: MediaKind,
        media: &MediaRef,
    ) -> Result<Option<StoredView>, StorageError> {
        let media = media.clone();
        self.database
            .run(move |connection| read_view(connection, kind, &media))
            .await
    }

    async fn write_view(
        &self,
        kind: MediaKind,
        media: &MediaRef,
        stored: StoredView,
    ) -> Result<(), StorageError> {
        let media = media.clone();
        self.database
            .run(move |connection| write_view(connection, kind, &media, &stored))
            .await
    }

    async fn read_units(&self, media: &MediaRef) -> Result<Option<UnitsView>, StorageError> {
        let media = media.clone();
        self.database
            .run(move |connection| read_units(connection, &media))
            .await
    }

    async fn write_units(&self, media: &MediaRef, units: UnitsView) -> Result<(), StorageError> {
        let media = media.clone();
        self.database
            .run(move |connection| write_units(connection, &media, &units))
            .await
    }
}

#[cfg(test)]
mod tests;
