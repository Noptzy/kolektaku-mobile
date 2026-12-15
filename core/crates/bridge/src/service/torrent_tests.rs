use std::sync::{Arc, Mutex};

use application::ports::{
    BoxFuture, TorrentEngine, TorrentIndex, TorrentPlayback, TorrentQuery, TorrentRequest,
    TorrentStatus, TorrentSubtitle, TorrentTrack,
};
use application::streaming::Cue;
use application::testing::FakeCatalog;
use domain::error::SourceError;
use domain::media::{MediaDetail, MediaId, MediaKind, MediaSummary, MediaTitle};
use domain::torrent::TorrentRelease;

use super::service_support::{Folder, state_with_catalog};
use super::subtitle::cues;
use super::torrent::{choices, save_settings, settings, start};
use crate::dto::media::{MediaKindDto, MediaRefDto};
use crate::dto::torrent::{DecodersDto, TorrentSettingsDto};

struct Index(Mutex<Vec<TorrentQuery>>);

impl TorrentIndex for Index {
    fn id(&self) -> &str {
        "best"
    }

    fn releases(
        &self,
        query: TorrentQuery,
    ) -> BoxFuture<'_, Result<Vec<TorrentRelease>, SourceError>> {
        self.0.lock().unwrap().push(query);
        Box::pin(async {
            Ok(vec![TorrentRelease {
                index: "best".into(),
                title: "[G] Frieren - 03 (1080p)".into(),
                info_hash: "c9e15763f722f23e98a29decdfae341b98d53056".into(),
                size_bytes: 1 << 30,
                seeders: Some(80),
                trusted: true,
                best: true,
                dual_audio: false,
                public: true,
                files: Vec::new(),
                trackers: vec!["udp://t.test/announce".into()],
            }])
        })
    }
}

#[derive(Default)]
struct Engine {
    started: Mutex<Vec<TorrentRequest>>,
    cache: Mutex<u64>,
}

impl TorrentEngine for Engine {
    fn start(
        &self,
        request: TorrentRequest,
    ) -> BoxFuture<'_, Result<TorrentPlayback, SourceError>> {
        self.started.lock().unwrap().push(request);
        Box::pin(async {
            Ok(TorrentPlayback {
                url: "http://127.0.0.1:9/a.mkv".into(),
                file_name: "a.mkv".into(),
                size_bytes: 9,
                tracks: vec![TorrentTrack {
                    name: "English".into(),
                    language: Some("en".into()),
                    dialogue: true,
                }],
            })
        })
    }

    fn status(&self) -> Option<TorrentStatus> {
        Some(TorrentStatus::default())
    }

    fn subtitles(&self) -> Vec<TorrentSubtitle> {
        vec![TorrentSubtitle {
            track: TorrentTrack {
                name: "English".into(),
                language: Some("en".into()),
                dialogue: true,
            },
            cues: vec![Cue {
                start_ms: 1_000,
                end_ms: 2_000,
                text: "Hello".into(),
            }],
        }]
    }

    fn stop(&self) -> BoxFuture<'_, ()> {
        Box::pin(async {})
    }

    fn set_cache_limit(&self, bytes: u64) {
        *self.cache.lock().unwrap() = bytes;
    }
}

fn frieren() -> MediaDetail {
    let mut summary = MediaSummary::new(
        MediaId::new(154_587).unwrap(),
        MediaKind::Anime,
        MediaTitle::new("Sousou no Frieren"),
    );
    summary.synonyms = vec!["Frieren".into()];
    MediaDetail::new(summary)
}

const DECODERS: DecodersDto = DecodersDto {
    h264: true,
    hevc: true,
    hevc_ten_bit: false,
    av1: false,
};

#[tokio::test]
async fn torrent_is_off_until_switched_on_and_the_cache_limit_reaches_the_engine() {
    let folder = Folder::new();
    let engine = Arc::new(Engine::default());
    let index = Arc::new(Index(Mutex::default()));
    let state = state_with_catalog(&folder, FakeCatalog::new().with_detail(frieren()))
        .await
        .with_torrent(vec![index.clone()], engine.clone());
    assert_eq!(
        settings(&state).await,
        TorrentSettingsDto {
            enabled: false,
            cache_mb: 2_048
        }
    );
    let reference = MediaRefDto::catalog(154_587);
    let off = choices(
        &state,
        MediaKindDto::Anime,
        &reference,
        3.0,
        DECODERS,
        false,
    )
    .await
    .unwrap();
    assert!(off.is_empty() && index.0.lock().unwrap().is_empty());
    save_settings(
        &state,
        TorrentSettingsDto {
            enabled: true,
            cache_mb: 1_024,
        },
    )
    .await
    .unwrap();
    assert_eq!(*engine.cache.lock().unwrap(), 1_024 * 1_048_576);
    let found = choices(
        &state,
        MediaKindDto::Anime,
        &reference,
        3.0,
        DECODERS,
        false,
    )
    .await
    .unwrap();
    assert_eq!(found.len(), 1);
    assert_eq!((found[0].resolution, found[0].best), (Some(1080), true));
    let asked = index.0.lock().unwrap()[0].clone();
    assert_eq!(asked.catalog_id, Some(154_587));
    assert_eq!(asked.titles[0], "Sousou no Frieren");
    state.network.set_offline(true);
    let offline = choices(
        &state,
        MediaKindDto::Anime,
        &reference,
        3.0,
        DECODERS,
        false,
    )
    .await
    .unwrap();
    assert!(offline.is_empty());
}

#[tokio::test]
async fn a_started_torrent_hands_over_its_tracks_and_cues() {
    let folder = Folder::new();
    let engine = Arc::new(Engine::default());
    let state = state_with_catalog(&folder, FakeCatalog::new().with_detail(frieren()))
        .await
        .with_torrent(vec![Arc::new(Index(Mutex::default()))], engine.clone());
    save_settings(
        &state,
        TorrentSettingsDto {
            enabled: true,
            cache_mb: 2_048,
        },
    )
    .await
    .unwrap();
    let reference = MediaRefDto::catalog(154_587);
    let choice = choices(
        &state,
        MediaKindDto::Anime,
        &reference,
        3.0,
        DECODERS,
        false,
    )
    .await
    .unwrap()
    .remove(0);
    let playback = start(&state, &choice, 3.0).await.unwrap();
    assert_eq!(playback.tracks[0].index, 0);
    assert_eq!(engine.started.lock().unwrap()[0].episode, 3);
    let plan = cues(&state, "torrent://0", &[], Some("en"), 0, false)
        .await
        .unwrap();
    assert_eq!(plan.cues[0].text, "Hello");
    assert!(
        cues(&state, "torrent://5", &[], None, 0, false)
            .await
            .is_err()
    );
}
