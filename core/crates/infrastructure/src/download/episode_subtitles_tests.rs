use std::sync::Arc;

use application::downloads::{CancelToken, MediaDownloader};
use application::testing::FakeTranslator;
use domain::download::DownloadSubtitles;
use domain::stream::{StreamKind, SubtitleTrack, SubtitleVariant};

use super::episode::EpisodeDownloader;
use super::episode_tests::{AUDIO, MASTER, VIDEO, folder, order};
use super::fake_bytes::FakeBytes;
use super::mkv::read_subtitles;
use super::sample_media::{audio_ts, video_ts};
use crate::http::{FakeHttp, HttpResponse};
use crate::storage::{Database, SqliteOfflineItems};

const ENGLISH: &str = "WEBVTT\n\n00:00:00.500 --> 00:00:01.500\nHello\n";

fn downloader(root: &std::path::Path, offline: Arc<SqliteOfflineItems>) -> EpisodeDownloader {
    let http = FakeHttp::replying(|request| {
        let body = match request.url.as_str() {
            "https://hls.test/master.m3u8" => MASTER,
            "https://hls.test/360/index.m3u8" => VIDEO,
            "https://hls.test/aud/index.m3u8" => AUDIO,
            "https://subs.test/en.vtt" => ENGLISH,
            _ => return Ok(HttpResponse::new(404, "")),
        };
        Ok(HttpResponse::new(200, body))
    });
    let bytes = FakeBytes::default()
        .with("https://hls.test/360/v0.ts", Ok(video_ts()))
        .with("https://hls.test/aud/a0.ts", Ok(audio_ts()))
        .with("https://v.test/ep.mp4", Ok(vec![1, 2, 3]));
    EpisodeDownloader::new(
        Arc::new(http),
        Arc::new(bytes),
        Arc::new(FakeTranslator::prefixing("ID:")),
        root.join("out"),
    )
    .with_offline(offline)
}

fn english() -> SubtitleTrack {
    SubtitleTrack {
        label: "English".into(),
        language: Some("en".into()),
        variant: SubtitleVariant::Full,
        url: "https://subs.test/en.vtt".into(),
        is_default: true,
    }
}

#[tokio::test]
async fn an_episode_keeps_the_translation_and_the_original_in_the_file_and_the_database() {
    let root = folder("two-tracks");
    let offline = Arc::new(SqliteOfflineItems::new(Database::in_memory().unwrap()));
    let mut wanted = order(StreamKind::Hls, "https://hls.test/master.m3u8");
    wanted.job.stream.subtitles = vec![english()];
    wanted.settings.subtitles = DownloadSubtitles::Original;
    let path = downloader(&root, offline.clone())
        .download(wanted, Arc::new(|_| {}), CancelToken::default())
        .await
        .unwrap();
    let file = std::fs::File::open(&path).unwrap();
    let tracks = read_subtitles(file).unwrap();
    let flags: Vec<(Option<&str>, bool)> = tracks
        .iter()
        .map(|track| (track.language.as_deref(), track.default))
        .collect();
    assert_eq!(flags, vec![(Some("id"), false), (Some("en"), true)]);
    assert_eq!(tracks[0].cues[0].text, "ID:Hello");
    let stored = offline.subtitles(9).await.unwrap().unwrap();
    assert_eq!(stored.len(), 2);
    assert_eq!(stored[1].cues[0].text, "Hello");
    let _ = std::fs::remove_dir_all(&root);
}

#[tokio::test]
async fn a_plain_video_file_still_gets_its_cues_kept() {
    let root = folder("plain-cues");
    let offline = Arc::new(SqliteOfflineItems::new(Database::in_memory().unwrap()));
    let mut wanted = order(StreamKind::Mp4, "https://v.test/ep.mp4");
    wanted.job.stream.subtitles = vec![english()];
    wanted.settings.subtitles = DownloadSubtitles::Translated;
    downloader(&root, offline.clone())
        .download(wanted, Arc::new(|_| {}), CancelToken::default())
        .await
        .unwrap();
    let stored = offline.subtitles(9).await.unwrap().unwrap();
    assert_eq!(stored[0].name, "Indonesia (terjemahan otomatis)");
    assert!(stored[0].default);
    let _ = std::fs::remove_dir_all(&root);
}
