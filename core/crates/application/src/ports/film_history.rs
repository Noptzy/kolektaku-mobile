use domain::error::StorageError;
use domain::film::{FilmProgress, FilmRef};

use super::BoxFuture;

pub trait FilmHistory: Send + Sync {
    fn save(&self, progress: FilmProgress) -> BoxFuture<'_, Result<(), StorageError>>;

    fn of(&self, reference: FilmRef) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>>;

    fn recent(&self, limit: u32) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>>;

    fn forget(&self, reference: FilmRef) -> BoxFuture<'_, Result<(), StorageError>>;
}
