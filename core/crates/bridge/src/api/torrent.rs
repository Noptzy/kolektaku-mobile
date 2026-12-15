use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::torrent::{
    DecodersDto, TorrentChoiceDto, TorrentPlaybackDto, TorrentSettingsDto, TorrentStatusDto,
};
use crate::error::BridgeError;
use crate::service::torrent;
use crate::state::global;

pub async fn torrent_settings() -> Result<TorrentSettingsDto, BridgeError> {
    Ok(torrent::settings(global()?).await)
}

pub async fn torrent_save_settings(chosen: TorrentSettingsDto) -> Result<(), BridgeError> {
    torrent::save_settings(global()?, chosen).await
}

pub async fn torrent_choices(
    kind: MediaKindDto,
    reference: MediaRefDto,
    episode: f64,
    decoders: DecodersDto,
    cellular: bool,
) -> Result<Vec<TorrentChoiceDto>, BridgeError> {
    torrent::choices(global()?, kind, &reference, episode, decoders, cellular).await
}

pub async fn torrent_start(
    choice: TorrentChoiceDto,
    episode: f64,
) -> Result<TorrentPlaybackDto, BridgeError> {
    torrent::start(global()?, &choice, episode).await
}

pub async fn torrent_status() -> Result<Option<TorrentStatusDto>, BridgeError> {
    Ok(torrent::status(global()?))
}

pub async fn torrent_stop() -> Result<(), BridgeError> {
    global()?.torrent.stop().await;
    Ok(())
}
