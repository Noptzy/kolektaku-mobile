use std::sync::Arc;
use std::time::Instant;

use application::film::{SubtitleVersions, distinct, on_every_timeline};
use application::streaming::{Cue, parse_vtt};
use domain::film::FilmSpot;
use infrastructure::http::{HttpClient, HttpRequest, ReqwestClient};
use infrastructure::sources::subtitle_library;

const FILMS: [(&str, &str); 11] = [
    ("spider", "tt9362722"),
    ("joker", "tt7286456"),
    ("endgame", "tt4154796"),
    ("troy", "tt0332452"),
    ("interstellar", "tt0816692"),
    ("dune2", "tt15239678"),
    ("topgun", "tt1745960"),
    ("batman", "tt1877830"),
    ("inception", "tt1375666"),
    ("oppen", "tt15398776"),
    ("wednesday", "tt13443470"),
];

async fn read(http: &Arc<dyn HttpClient>, urls: Vec<String>) -> Vec<Vec<Cue>> {
    let mut found = Vec::new();
    for url in urls {
        if let Ok(answer) = http.send(HttpRequest::get(&url)).await {
            found.push(parse_vtt(&answer.body));
        }
    }
    found
}

#[tokio::test]
#[ignore = "talks to the real site"]
async fn indonesian_lines_reach_every_known_timeline() {
    rustls::crypto::ring::default_provider()
        .install_default()
        .ok();
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::standard().unwrap());
    let library = SubtitleVersions::new(subtitle_library(&http, &[]));
    for (name, id) in FILMS {
        let spot = (name == "wednesday").then_some(FilmSpot {
            season: 1,
            episode: 1,
        });
        let mut texts = Vec::new();
        for (language, most) in [("id", 6), ("en", 15)] {
            let tracks = library.in_language(id, spot, language, most).await;
            let urls = tracks.into_iter().map(|track| track.url).collect();
            texts.push(distinct(read(&http, urls).await));
        }
        let (guides, own) = (texts.pop().unwrap(), texts.pop().unwrap());
        let (known, count) = (own.len(), guides.len());
        let clock = Instant::now();
        let all = on_every_timeline(own, guides, 13);
        let took = clock.elapsed();
        println!(
            "{name}: {known} asli, {count} patokan, {} semuanya, {took:?}",
            all.len()
        );
        assert!(known > 0 && all.len() >= known);
        if let Ok(folder) = std::env::var("KOLEKTAKU_VERSIONS") {
            let body = serde_json::to_string(&all).unwrap();
            std::fs::write(format!("{folder}/w_{name}.json"), body).unwrap();
        }
    }
}
