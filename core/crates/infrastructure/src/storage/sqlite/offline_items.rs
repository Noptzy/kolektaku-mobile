use application::streaming::Cue;
use domain::error::StorageError;
use domain::media::{MediaKind, MediaRef};
use rusqlite::{Connection, OptionalExtension, params};
use serde::{Deserialize, Serialize};

use super::database::Database;
use super::rows::{encode, media_key};

pub const LARGEST_COVER_BYTES: usize = 200 * 1024;

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct StoredSubtitle {
    pub name: String,
    pub language: Option<String>,
    pub default: bool,
    pub cues: Vec<Cue>,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct OfflineTitle {
    pub title: String,
    pub synopsis: Option<String>,
    pub episodes: Option<u32>,
}

pub struct SqliteOfflineItems {
    database: Database,
}

fn read_subtitles(
    connection: &Connection,
    id: i64,
) -> rusqlite::Result<Option<Vec<StoredSubtitle>>> {
    let text: Option<String> = connection
        .query_row(
            "SELECT tracks FROM offline_subtitles WHERE download_id = ?1",
            [id],
            |row| row.get(0),
        )
        .optional()?;
    Ok(text.and_then(|text| serde_json::from_str(&text).ok()))
}

fn read_title(
    connection: &Connection,
    kind: MediaKind,
    media: &MediaRef,
) -> rusqlite::Result<Option<(OfflineTitle, Option<Vec<u8>>)>> {
    let row: Option<(String, Option<Vec<u8>>)> = connection
        .query_row(
            "SELECT info, cover FROM offline_title WHERE kind = ?1 AND media_key = ?2",
            params![kind.as_str(), media_key(media)?],
            |row| Ok((row.get(0)?, row.get(1)?)),
        )
        .optional()?;
    Ok(row.and_then(|(text, cover)| Some((serde_json::from_str(&text).ok()?, cover))))
}

impl SqliteOfflineItems {
    pub fn new(database: Database) -> Self {
        Self { database }
    }

    pub async fn save_subtitles(
        &self,
        id: i64,
        tracks: Vec<StoredSubtitle>,
    ) -> Result<(), StorageError> {
        self.database
            .run(move |connection| {
                connection.execute(
                    "INSERT OR REPLACE INTO offline_subtitles(download_id, tracks) VALUES (?1, ?2)",
                    params![id, encode(&tracks)?],
                )?;
                Ok(())
            })
            .await
    }

    pub async fn subtitles(&self, id: i64) -> Result<Option<Vec<StoredSubtitle>>, StorageError> {
        self.database
            .run(move |connection| read_subtitles(connection, id))
            .await
    }

    pub async fn forget_subtitles(&self, id: i64) -> Result<(), StorageError> {
        self.database
            .run(move |connection| {
                connection.execute("DELETE FROM offline_subtitles WHERE download_id = ?1", [id])?;
                Ok(())
            })
            .await
    }

    pub async fn save_title(
        &self,
        kind: MediaKind,
        media: &MediaRef,
        info: OfflineTitle,
        cover: Option<Vec<u8>>,
    ) -> Result<(), StorageError> {
        let media = media.clone();
        let cover = cover.filter(|bytes| bytes.len() <= LARGEST_COVER_BYTES);
        self.database
            .run(move |connection| {
                connection.execute(
                    "INSERT INTO offline_title(kind, media_key, info, cover) VALUES (?1, ?2, ?3, ?4)
                     ON CONFLICT(kind, media_key) DO UPDATE SET info = excluded.info,
                     cover = COALESCE(excluded.cover, offline_title.cover)",
                    params![kind.as_str(), media_key(&media)?, encode(&info)?, cover],
                )?;
                Ok(())
            })
            .await
    }

    pub async fn title(
        &self,
        kind: MediaKind,
        media: &MediaRef,
    ) -> Result<Option<(OfflineTitle, Option<Vec<u8>>)>, StorageError> {
        let media = media.clone();
        self.database
            .run(move |connection| read_title(connection, kind, &media))
            .await
    }
}

#[cfg(test)]
mod tests;
