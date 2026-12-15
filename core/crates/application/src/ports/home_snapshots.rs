use std::future::Future;

use domain::error::StorageError;
use domain::media::MediaKind;

use crate::catalog::{HomePart, HomeSection};

#[derive(Debug, Clone, PartialEq)]
pub struct StoredHome {
    pub sections: Vec<HomeSection>,
    pub fetched_at_secs: u64,
}

pub trait HomeSnapshots: Send + Sync {
    fn read(
        &self,
        kind: MediaKind,
        part: HomePart,
    ) -> impl Future<Output = Result<Option<StoredHome>, StorageError>> + Send;

    fn write(
        &self,
        kind: MediaKind,
        part: HomePart,
        stored: StoredHome,
    ) -> impl Future<Output = Result<(), StorageError>> + Send;
}
