use std::sync::Arc;

use application::testing::FakeClock;
use domain::error::SourceError;

use super::{GatedClient, NetworkGate, OFFLINE_MODE};
use crate::http::{FakeHttp, HttpClient, HttpRequest, HttpResponse};

fn gate(clock: Arc<FakeClock>) -> Arc<NetworkGate> {
    Arc::new(NetworkGate::new(clock))
}

#[tokio::test]
async fn offline_mode_refuses_every_request_without_touching_the_network() {
    let gate = gate(Arc::new(FakeClock::at(100)));
    let inner = Arc::new(FakeHttp::always(HttpResponse::new(200, "ok")));
    let client = GatedClient::new(inner.clone(), gate.clone());
    gate.set_offline(true);
    let refused = client.send(HttpRequest::get("https://a.test/")).await;
    assert!(matches!(refused, Err(SourceError::Network(reason)) if reason == OFFLINE_MODE));
    assert!(inner.requests().is_empty());
    gate.set_offline(false);
    assert!(
        client
            .send(HttpRequest::get("https://a.test/"))
            .await
            .is_ok()
    );
    assert_eq!(inner.requests().len(), 1);
}

#[tokio::test]
async fn three_network_failures_in_a_row_look_like_no_internet() {
    let clock = Arc::new(FakeClock::at(1_000));
    let gate = gate(clock.clone());
    let failing = Arc::new(FakeHttp::scripted(vec![
        Err(SourceError::Network("dns".into())),
        Err(SourceError::Network("dns".into())),
        Err(SourceError::Network("dns".into())),
    ]));
    let client = GatedClient::new(failing, gate.clone());
    for _ in 0..2 {
        let _ = client.send(HttpRequest::get("https://a.test/")).await;
    }
    assert!(!gate.looks_down());
    let _ = client.send(HttpRequest::get("https://a.test/")).await;
    assert!(gate.looks_down());
    clock.advance(61);
    assert!(!gate.looks_down());
}

#[test]
fn any_answer_from_a_server_clears_the_trouble() {
    let gate = gate(Arc::new(FakeClock::at(5)));
    for _ in 0..3 {
        gate.record::<()>(&Err(SourceError::Network("down".into())));
    }
    assert!(gate.looks_down());
    gate.record::<()>(&Err(SourceError::NotFound("404".into())));
    assert!(!gate.looks_down());
}
