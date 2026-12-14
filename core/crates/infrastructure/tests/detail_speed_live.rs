use std::sync::Arc;
use std::time::Instant;

#[allow(dead_code)]
mod trace_support;

use application::ports::MetadataCatalog;
use application::sources::{ResolveSources, SourceHealth};
use domain::media::MediaKind;
use infrastructure::clock::SystemClock;
use infrastructure::http::{DohResolver, HttpClient, ReqwestClient};
use infrastructure::sources::doh_hosts;
use infrastructure::sources::registry::{SourceEnv, SourceRegistry, all_defaults};
use infrastructure::storage::JsonSourceLinkStore;
use trace_support::{catalog_and_registry, env_text};

#[tokio::test]
#[ignore]
async fn each_source_answers_the_detail_search_in_time() {
    rustls::crypto::ring::default_provider()
        .install_default()
        .ok();
    let (catalog, _, clock) = catalog_and_registry();
    let settings = infrastructure::config::merge(&all_defaults(), None).settings;
    let doh = Arc::new(DohResolver::new(
        Arc::new(ReqwestClient::standard().unwrap()),
        Arc::new(SystemClock),
    ));
    doh.set_hosts(doh_hosts(&settings));
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::resolving_with(doh).unwrap());
    let env = SourceEnv {
        http,
        clock: clock.clone(),
    };
    let registry = SourceRegistry::build(&env, &settings);
    let title = env_text("TRACE_TITLES", "Tensei Goblin Dakedo Shitsumon Aru?");
    let media = catalog
        .search(MediaKind::Anime, &title, 1)
        .await
        .unwrap()
        .items
        .remove(0);
    println!("judul {:?} id {}", media.title.romaji, media.id.get());
    let folder =
        std::env::temp_dir().join(format!("kolektaku-detail-speed-{}", std::process::id()));
    std::fs::create_dir_all(&folder).unwrap();
    for source in registry.for_kind(MediaKind::Anime) {
        let store = Arc::new(JsonSourceLinkStore::new(
            folder.join(format!("{}.json", source.info().id)),
        ));
        let health = Arc::new(SourceHealth::new(clock.clone()));
        let resolver = ResolveSources::new(vec![source.clone()], store, health, clock.clone());
        let started = Instant::now();
        let found = match resolver.execute(&media).await {
            Ok(resolved) => resolved.best().map_or("tidak ada".to_string(), |link| {
                format!("cocok {}", link.item)
            }),
            Err(error) => format!("gagal {error}"),
        };
        println!(
            "{:<12} {:>6.1} dtk {:?}",
            source.info().id.to_string(),
            started.elapsed().as_secs_f64(),
            found
        );
    }
}
