use std::sync::Arc;

use infrastructure::clock::SystemClock;
use infrastructure::http::{DohResolver, HttpClient, HttpRequest, ReqwestClient};

#[tokio::test]
#[ignore]
async fn a_site_blocked_by_the_isp_dns_is_reached_over_doh() {
    rustls::crypto::ring::default_provider()
        .install_default()
        .ok();
    let doh = Arc::new(DohResolver::new(
        Arc::new(ReqwestClient::standard().unwrap()),
        Arc::new(SystemClock),
    ));
    doh.set_hosts(vec!["kuramanime.ing".into(), "*.kuramanime.ing".into()]);
    let client = ReqwestClient::resolving_with(doh.clone()).unwrap();
    let started = std::time::Instant::now();
    let response = client
        .send(HttpRequest::get("https://v20.kuramanime.ing/"))
        .await
        .unwrap();
    println!("status {} in {:?}", response.status, started.elapsed());
    assert!(response.status < 500);
    let addresses = doh.addresses("v20.kuramanime.ing").await.unwrap();
    assert!(
        addresses
            .iter()
            .all(|address| address.to_string() != "36.86.63.185")
    );
}
