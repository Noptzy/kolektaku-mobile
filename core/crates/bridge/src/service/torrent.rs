use application::detail::MediaView;
use application::ports::{DetailSnapshots, MetadataCatalog, TorrentQuery, TorrentRequest};
use application::streaming::Cue;
use application::torrent::{PickRules, find_releases};
use domain::library::LibraryRepository;
use domain::media::{MediaKind, MediaRef};

use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::torrent::{
    DecodersDto, TorrentChoiceDto, TorrentPlaybackDto, TorrentSettingsDto, TorrentStatusDto,
};
use crate::error::BridgeError;
use crate::state::AppState;

pub const TORRENT_PREFERENCE: &str = "torrent";
pub const CACHE_PREFERENCE: &str = "torrentCacheMb";
pub const DEFAULT_CACHE_MB: u32 = 2_048;
const MEGABYTE: u64 = 1_048_576;
const TITLES_KEPT: usize = 3;

pub async fn settings<C: MetadataCatalog>(state: &AppState<C>) -> TorrentSettingsDto {
    let read = |name| async move { state.library.preference(name).await.ok().flatten() };
    TorrentSettingsDto {
        enabled: read(TORRENT_PREFERENCE).await.as_deref() == Some("1"),
        cache_mb: read(CACHE_PREFERENCE)
            .await
            .and_then(|value| value.parse().ok())
            .unwrap_or(DEFAULT_CACHE_MB),
    }
}

pub async fn save_settings<C: MetadataCatalog>(
    state: &AppState<C>,
    chosen: TorrentSettingsDto,
) -> Result<(), BridgeError> {
    let enabled = if chosen.enabled { "1" } else { "0" };
    state
        .library
        .set_preference(TORRENT_PREFERENCE, enabled)
        .await?;
    let cache = chosen.cache_mb.to_string();
    state
        .library
        .set_preference(CACHE_PREFERENCE, &cache)
        .await?;
    state
        .torrent
        .set_cache_limit(u64::from(chosen.cache_mb) * MEGABYTE);
    if !chosen.enabled {
        state.torrent.stop().await;
    }
    Ok(())
}

async fn titles_of<C: MetadataCatalog>(
    state: &AppState<C>,
    kind: MediaKind,
    media: &MediaRef,
) -> (Option<u64>, Vec<String>) {
    let stored = state
        .detail_snapshots
        .read_view(kind, media)
        .await
        .ok()
        .flatten();
    let (id, mut titles) = match stored.map(|stored| stored.view) {
        Some(MediaView::Catalog(view)) => {
            let summary = &view.detail.summary;
            let mut titles = vec![summary.title.romaji.clone()];
            titles.extend(summary.title.english.clone());
            titles.extend(summary.synonyms.iter().cloned());
            (Some(summary.id.get()), titles)
        }
        Some(MediaView::Site(view)) => {
            (view.detail.catalog_id, vec![view.detail.item.title.clone()])
        }
        None => match media {
            MediaRef::Catalog { id } => match state.catalog.detail(kind, *id).await {
                Ok(detail) => {
                    let title = &detail.summary.title;
                    let english = title.english.clone();
                    (
                        Some(id.get()),
                        std::iter::once(title.romaji.clone())
                            .chain(english)
                            .collect(),
                    )
                }
                Err(_) => (Some(id.get()), Vec::new()),
            },
            MediaRef::Source { .. } => (None, Vec::new()),
        },
    };
    titles.dedup();
    titles.truncate(TITLES_KEPT);
    (id, titles)
}

pub async fn choices<C: MetadataCatalog>(
    state: &AppState<C>,
    kind: MediaKindDto,
    reference: &MediaRefDto,
    episode: f64,
    decoders: DecodersDto,
    cellular: bool,
) -> Result<Vec<TorrentChoiceDto>, BridgeError> {
    if !settings(state).await.enabled || state.network.is_offline() {
        return Ok(Vec::new());
    }
    let media = reference.require()?;
    let (catalog_id, titles) = titles_of(state, kind.into(), &media).await;
    let number = episode.round() as u32;
    let query = TorrentQuery {
        catalog_id,
        titles,
        episode: number,
    };
    let rules = PickRules {
        episode: number,
        decoders: decoders.into(),
        bytes_per_sec: None,
        cellular,
    };
    let picked = find_releases(&state.torrent_indexes, &query, &rules).await?;
    Ok(picked.iter().map(Into::into).collect())
}

pub async fn start<C: MetadataCatalog>(
    state: &AppState<C>,
    choice: &TorrentChoiceDto,
    episode: f64,
) -> Result<TorrentPlaybackDto, BridgeError> {
    let request = TorrentRequest {
        info_hash: choice.info_hash.clone(),
        trackers: choice.trackers.clone(),
        file_path: choice.file_path.clone(),
        episode: episode.round() as u32,
    };
    Ok(state.torrent.start(request).await?.into())
}

pub fn status<C: MetadataCatalog>(state: &AppState<C>) -> Option<TorrentStatusDto> {
    state.torrent.status().map(Into::into)
}

pub fn cues<C: MetadataCatalog>(state: &AppState<C>, index: usize) -> Option<Vec<Cue>> {
    state
        .torrent
        .subtitles()
        .get(index)
        .map(|subtitle| subtitle.cues.clone())
}
