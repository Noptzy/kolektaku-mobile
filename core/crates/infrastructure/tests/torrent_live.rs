use std::sync::Arc;
use std::time::Instant;

use application::ports::{TorrentEngine, TorrentQuery, TorrentRequest};
use application::torrent::{Decoders, PickRules, find_releases};
use infrastructure::clock::SystemClock;
use infrastructure::config::merge;
use infrastructure::http::{DohResolver, HttpClient, ReqwestClient};
use infrastructure::sources::{doh_hosts, torrent_defaults, torrent_indexes};
use infrastructure::torrent::RqbitEngine;
use tokio::io::{AsyncReadExt, AsyncWriteExt};

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
#[ignore]
async fn a_release_streams_without_uploading_and_closes_quickly() {
    let settings = merge(&torrent_defaults(), None).settings;
    let doh = Arc::new(DohResolver::new(
        Arc::new(ReqwestClient::standard().unwrap()),
        Arc::new(SystemClock),
    ));
    doh.set_hosts(doh_hosts(&settings));
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::resolving_with(doh).unwrap());
    let indexes = torrent_indexes(&http, &settings);
    let title = std::env::var("TORRENT_TITLE").unwrap_or_else(|_| "Sousou no Frieren".into());
    let query = TorrentQuery {
        catalog_id: None,
        titles: vec![title],
        episode: 1,
    };
    let rules = PickRules {
        episode: 1,
        decoders: Decoders::COMMON,
        bytes_per_sec: None,
        cellular: true,
    };
    let picked = find_releases(&indexes, &query, &rules).await.unwrap();
    let choice = picked
        .iter()
        .filter(|pick| pick.release.seeders.unwrap_or(0) >= 50)
        .min_by_key(|pick| pick.episode_bytes)
        .expect("a well seeded release");
    println!(
        "rilis {} ({} MB, {:?} seeder)",
        choice.release.title,
        choice.episode_bytes / 1_048_576,
        choice.release.seeders
    );
    let folder =
        std::env::temp_dir().join(format!("kolektaku-torrent-live-{}", std::process::id()));
    let engine = RqbitEngine::new(folder.clone());
    let started = Instant::now();
    let playback = engine
        .start(TorrentRequest {
            info_hash: choice.release.info_hash.clone(),
            trackers: choice.release.trackers.clone(),
            file_path: choice.file.as_ref().map(|file| file.path.clone()),
            episode: 1,
        })
        .await
        .unwrap();
    println!(
        "siap dalam {:.1}s: {}",
        started.elapsed().as_secs_f64(),
        playback.url
    );
    let port: u16 = playback
        .url
        .split(':')
        .nth(2)
        .unwrap()
        .split('/')
        .next()
        .unwrap()
        .parse()
        .unwrap();
    let mut socket = tokio::net::TcpStream::connect(("127.0.0.1", port))
        .await
        .unwrap();
    socket
        .write_all(b"GET / HTTP/1.1\r\nRange: bytes=0-1048575\r\n\r\n")
        .await
        .unwrap();
    let mut answer = Vec::new();
    socket.read_to_end(&mut answer).await.unwrap();
    assert!(answer.starts_with(b"HTTP/1.1 206"));
    assert!(answer.len() > 1_048_576);
    tokio::time::sleep(std::time::Duration::from_secs(10)).await;
    println!("trek {:?}", playback.tracks);
    for subtitle in engine.subtitles() {
        let sample = subtitle
            .cues
            .iter()
            .take(2)
            .map(|cue| cue.text.clone())
            .collect::<Vec<_>>();
        println!(
            "cue {} {:?}: {} {:?}",
            subtitle.track.name,
            subtitle.track.language,
            subtitle.cues.len(),
            sample
        );
    }
    assert!(!playback.tracks.is_empty());
    let status = engine.status().unwrap();
    println!("status {status:?}");
    assert_eq!(status.uploaded_bytes, 0);
    let closing = Instant::now();
    engine.stop().await;
    println!("tutup dalam {:.2}s", closing.elapsed().as_secs_f64());
    assert!(closing.elapsed().as_secs_f64() <= 2.5);
    assert!(engine.status().is_none());
    let _ = std::fs::remove_dir_all(&folder);
}
