use std::collections::HashMap;
use std::sync::Mutex;

use domain::error::StorageError;
use domain::media::MediaKind;

use crate::catalog::HomePart;
use crate::ports::{HomeSnapshots, StoredHome};

#[derive(Default)]
pub struct MemoryHomeSnapshots {
    stored: Mutex<HashMap<(MediaKind, HomePart), StoredHome>>,
    writes: Mutex<usize>,
}

impl MemoryHomeSnapshots {
    pub fn new() -> Self {
        Self::default()
    }

    pub fn with(self, kind: MediaKind, part: HomePart, stored: StoredHome) -> Self {
        self.stored.lock().unwrap().insert((kind, part), stored);
        self
    }

    pub fn get(&self, kind: MediaKind, part: HomePart) -> Option<StoredHome> {
        self.stored.lock().unwrap().get(&(kind, part)).cloned()
    }

    pub fn writes(&self) -> usize {
        *self.writes.lock().unwrap()
    }
}

impl HomeSnapshots for MemoryHomeSnapshots {
    async fn read(
        &self,
        kind: MediaKind,
        part: HomePart,
    ) -> Result<Option<StoredHome>, StorageError> {
        Ok(self.get(kind, part))
    }

    async fn write(
        &self,
        kind: MediaKind,
        part: HomePart,
        stored: StoredHome,
    ) -> Result<(), StorageError> {
        *self.writes.lock().unwrap() += 1;
        self.stored.lock().unwrap().insert((kind, part), stored);
        Ok(())
    }
}
