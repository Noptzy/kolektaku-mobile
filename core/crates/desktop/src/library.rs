use application::ports::BoxFuture;
use bridge::dto::cards::{HomeSectionDto, MediaCardDto};
use bridge::dto::credits::MediaDetailDto;
use bridge::dto::embed::EmbedPlaybackDto;
use bridge::error::BridgeError;

pub type Answer<'a, T> = BoxFuture<'a, Result<T, BridgeError>>;

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct EpisodeWish {
    pub anime: u64,
    pub episode: f64,
    pub dubbed: bool,
}

pub trait Library: Send + Sync {
    fn home(&self) -> Answer<'_, Vec<HomeSectionDto>>;
    fn search(&self, query: String) -> Answer<'_, Vec<MediaCardDto>>;
    fn anime(&self, id: u64) -> Answer<'_, MediaDetailDto>;
    fn translate(&self, text: String) -> Answer<'_, String>;
    fn stream(&self, wish: EpisodeWish) -> Answer<'_, EmbedPlaybackDto>;
}
