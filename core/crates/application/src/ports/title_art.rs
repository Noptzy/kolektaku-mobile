use domain::error::SourceError;
use domain::media::{TitleArt, TitleTarget};

use super::BoxFuture;

pub trait TitleArtSource: Send + Sync {
    fn art(&self, target: TitleTarget) -> BoxFuture<'_, Result<TitleArt, SourceError>>;
}
