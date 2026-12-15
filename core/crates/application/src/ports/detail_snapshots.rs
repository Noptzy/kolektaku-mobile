use std::future::Future;

use domain::error::StorageError;
use domain::media::{MediaKind, MediaRef};

use crate::detail::{MediaView, UnitsView};

#[derive(Debug, Clone, PartialEq)]
pub struct StoredView {
    pub view: MediaView,
    pub fetched_at_secs: u64,
}

pub trait DetailSnapshots: Send + Sync {
    fn read_view(
        &self,
        kind: MediaKind,
        media: &MediaRef,
    ) -> impl Future<Output = Result<Option<StoredView>, StorageError>> + Send;

    fn write_view(
        &self,
        kind: MediaKind,
        media: &MediaRef,
        stored: StoredView,
    ) -> impl Future<Output = Result<(), StorageError>> + Send;

    fn read_units(
        &self,
        media: &MediaRef,
    ) -> impl Future<Output = Result<Option<UnitsView>, StorageError>> + Send;

    fn write_units(
        &self,
        media: &MediaRef,
        units: UnitsView,
    ) -> impl Future<Output = Result<(), StorageError>> + Send;
}
