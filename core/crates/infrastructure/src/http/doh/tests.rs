use std::sync::Arc;

use application::testing::FakeClock;

use super::DohResolver;
use crate::http::{FakeHttp, HttpResponse};

const ANSWER: &str = r#"{"Status":0,"Answer":[{"type":1,"TTL":120,"data":"104.21.66.92"}]}"#;

fn resolver(http: Arc<FakeHttp>, clock: Arc<FakeClock>) -> DohResolver {
    let resolver = DohResolver::new(http, clock);
    resolver.set_hosts(vec!["site.test".into(), "*.site.test".into()]);
    resolver
}

#[tokio::test]
async fn flagged_hosts_are_resolved_over_https_and_kept_for_their_ttl() {
    let clock = Arc::new(FakeClock::at(1_000));
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, ANSWER)));
    let resolver = resolver(http.clone(), clock.clone());
    let first = resolver.addresses("v20.site.test").await.unwrap();
    assert_eq!(first[0].to_string(), "104.21.66.92");
    let sent = &http.requests()[0];
    assert!(
        sent.url
            .starts_with("https://cloudflare-dns.com/dns-query?name=v20.site.test&type=A")
    );
    assert!(
        sent.headers
            .iter()
            .any(|(name, value)| name == "accept" && value == "application/dns-json")
    );
    resolver.addresses("v20.site.test").await.unwrap();
    assert_eq!(http.requests().len(), 1);
    clock.advance(121);
    resolver.addresses("v20.site.test").await.unwrap();
    assert_eq!(http.requests().len(), 2);
}

#[tokio::test]
async fn only_flagged_hosts_are_handled_and_failures_give_way_to_the_system() {
    let clock = Arc::new(FakeClock::at(1_000));
    let http = Arc::new(FakeHttp::always(HttpResponse::new(503, "")));
    let resolver = resolver(http, clock);
    assert!(resolver.handles("site.test"));
    assert!(!resolver.handles("other.test"));
    assert_eq!(resolver.addresses("site.test").await, None);
}

#[tokio::test]
async fn a_page_on_a_flagged_host_gives_its_safe_address() {
    let clock = Arc::new(FakeClock::at(1_000));
    let http = Arc::new(FakeHttp::always(HttpResponse::new(200, ANSWER)));
    let resolver = resolver(http, clock);
    let found = |page: &'static str| resolver.safe_address(page);
    assert_eq!(
        found("https://v20.site.test/anime/1").await.as_deref(),
        Some("104.21.66.92")
    );
    assert_eq!(found("https://other.test/").await, None);
    assert_eq!(found("bukan alamat").await, None);
}
