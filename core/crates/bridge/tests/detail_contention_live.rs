use std::time::Instant;

use bridge::dto::media::{MediaKindDto, MediaRefDto};
use bridge::service::detail::media_detail;
use bridge::service::home_warmup::warm_home;
use bridge::service::prepare::prepare_ahead;
use bridge::state::build_production;

#[tokio::test(flavor = "multi_thread", worker_threads = 4)]
#[ignore]
async fn a_detail_opens_quickly_while_home_warms_and_data_is_prepared() {
    let folder =
        std::env::temp_dir().join(format!("kolektaku-contention-live-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&folder);
    std::fs::create_dir_all(&folder).unwrap();
    let state: &'static _ = Box::leak(Box::new(build_production(&folder).await.unwrap()));
    warm_home(state);
    let preparing = tokio::spawn(async move {
        let started = Instant::now();
        let summary = prepare_ahead(state, 480).await;
        println!(
            "prepare done in {:.1}s: {summary:?}",
            started.elapsed().as_secs_f64()
        );
    });
    tokio::time::sleep(std::time::Duration::from_secs(8)).await;
    for id in [209_219u64, 185_660, 171_018] {
        let started = Instant::now();
        let view = media_detail(state, MediaKindDto::Anime, &MediaRefDto::catalog(id)).await;
        println!(
            "detail {id}: ok={} in {:.1}s",
            view.is_ok(),
            started.elapsed().as_secs_f64()
        );
    }
    preparing.abort();
}
