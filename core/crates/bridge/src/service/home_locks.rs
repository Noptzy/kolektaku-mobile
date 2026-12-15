use std::collections::HashMap;
use std::sync::{Arc, Mutex};

use application::catalog::HomePart;
use domain::media::MediaKind;
use tokio::sync::{Mutex as AsyncMutex, MutexGuard, OwnedMutexGuard};

type PartLock = Arc<AsyncMutex<()>>;

#[derive(Default)]
pub struct HomeLocks {
    locks: Mutex<HashMap<(MediaKind, HomePart), PartLock>>,
    feed: AsyncMutex<u64>,
}

impl HomeLocks {
    pub async fn hold(&self, kind: MediaKind, part: HomePart) -> OwnedMutexGuard<()> {
        let lock = self
            .locks
            .lock()
            .unwrap()
            .entry((kind, part))
            .or_default()
            .clone();
        lock.lock_owned().await
    }

    pub async fn feed_turn(&self) -> MutexGuard<'_, u64> {
        self.feed.lock().await
    }
}
