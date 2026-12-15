use std::sync::Arc;

use application::ports::TorrentQuery;
use infrastructure::clock::SystemClock;
use infrastructure::config::merge;
use infrastructure::http::{DohResolver, HttpClient, ReqwestClient};
use infrastructure::sources::{doh_hosts, torrent_defaults, torrent_indexes};

#[tokio::test]
#[ignore]
async fn both_indexes_answer_for_a_known_title() {
    let settings = merge(&torrent_defaults(), None).settings;
    let doh = Arc::new(DohResolver::new(
        Arc::new(ReqwestClient::standard().unwrap()),
        Arc::new(SystemClock),
    ));
    doh.set_hosts(doh_hosts(&settings));
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::resolving_with(doh).unwrap());
    for index in torrent_indexes(&http, &settings) {
        let query = TorrentQuery {
            catalog_id: Some(154_587),
            titles: vec!["Sousou no Frieren".into()],
            episode: 1,
        };
        let started = std::time::Instant::now();
        let found = index.releases(query).await.unwrap();
        println!(
            "{} {} rilis dalam {:.1}s",
            index.id(),
            found.len(),
            started.elapsed().as_secs_f64()
        );
        assert!(!found.is_empty());
    }
}
