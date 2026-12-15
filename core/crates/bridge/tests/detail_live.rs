use std::time::Instant;

use bridge::dto::media::{MediaKindDto, MediaRefDto};
use bridge::service::detail::media_detail;
use bridge::state::build_production;

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
#[ignore]
async fn a_cold_detail_opens_quickly() {
    let folder = std::env::temp_dir().join(format!("kolektaku-detail-live-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&folder);
    std::fs::create_dir_all(&folder).unwrap();
    let state = build_production(&folder).await.unwrap();
    let id: u64 = std::env::var("DETAIL_ID")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(209_219);
    let idle: u64 = std::env::var("DETAIL_IDLE_SECS")
        .ok()
        .and_then(|v| v.parse().ok())
        .unwrap_or(0);
    for round in 0..2u64 {
        if round == 1 && idle > 0 {
            tokio::time::sleep(std::time::Duration::from_secs(idle)).await;
        }
        let id = id + round * 3;
        let started = Instant::now();
        let view = media_detail(&state, MediaKindDto::Anime, &MediaRefDto::catalog(id)).await;
        let links = view
            .as_ref()
            .map(|view| view.catalog.as_ref().map_or(0, |c| c.sources.len()));
        println!(
            "round {round}: {:?} in {:.1}s",
            links.map_err(|e| e.detail.clone()),
            started.elapsed().as_secs_f64()
        );
    }
}
