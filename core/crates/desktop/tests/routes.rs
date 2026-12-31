use std::sync::Arc;

use axum::body::Body;
use axum::http::{Request, StatusCode, header};
use desktop::router::router;
use http_body_util::BodyExt;
use serde_json::{Value, json};
use tower::ServiceExt;

mod support;

use support::Shelf;

async fn send(request: Request<Body>) -> (StatusCode, String, String) {
    let app = router(Arc::new(Shelf), std::path::Path::new("missing"));
    let answer = app.oneshot(request).await.unwrap();
    let policy = answer
        .headers()
        .get(header::CONTENT_SECURITY_POLICY)
        .map(|value| value.to_str().unwrap().to_string())
        .unwrap_or_default();
    let status = answer.status();
    let body = answer.into_body().collect().await.unwrap().to_bytes();
    (status, String::from_utf8(body.to_vec()).unwrap(), policy)
}

fn request(path: &str) -> axum::http::request::Builder {
    Request::builder()
        .uri(path)
        .header(header::HOST, "localhost:4310")
}

async fn get(path: &str) -> (StatusCode, Value) {
    let (status, body, _) = send(request(path).body(Body::empty()).unwrap()).await;
    (status, serde_json::from_str(&body).unwrap())
}

#[tokio::test]
async fn home_lists_only_titles_the_catalog_knows() {
    let (status, body) = get("/api/home").await;
    assert_eq!(status, StatusCode::OK);
    assert_eq!(body[0]["id"], "trending");
    assert_eq!(body[0]["cards"].as_array().unwrap().len(), 1);
    assert_eq!(body[0]["cards"][0]["id"], 7);
}

#[tokio::test]
async fn a_search_needs_words() {
    assert_eq!(get("/api/search?q=%20").await.1, json!([]));
    assert_eq!(get("/api/search?q=beta").await.1[0]["title"], "beta");
}

#[tokio::test]
async fn an_anime_lists_the_episodes_that_have_aired() {
    let (_, body) = get("/api/anime/7").await;
    let list = body["list"].as_array().unwrap();
    assert_eq!(list.len(), 3);
    assert_eq!(list[1]["title"], "Kedua");
    assert_eq!(list[1]["score"], 8.5);
    assert_eq!(list[1]["story"], "Isi");
    assert_eq!(body["seasons"].as_array().unwrap().len(), 1);
    assert_eq!(list[2]["title"], Value::Null);
    let (status, problem) = get("/api/anime/9").await;
    assert_eq!(status, StatusCode::NOT_FOUND);
    assert_eq!(problem["message"], "Judul ini tidak ditemukan.");
}

#[tokio::test]
async fn a_stream_points_to_a_player_that_frames_only_its_hosts() {
    let (_, body) = get("/api/stream?anime=7&episode=2&voice=dub").await;
    let player = body["player"].as_str().unwrap();
    assert_eq!(player, "/player?anime=7&episode=2&voice=dub");
    let (status, page, policy) = send(request(player).body(Body::empty()).unwrap()).await;
    assert_eq!(status, StatusCode::OK);
    assert!(page.contains("callHandler") && page.ends_with("2 true"));
    assert!(policy.contains("frame-src https://video.test;"));
}

#[tokio::test]
async fn a_text_is_translated_unless_it_is_empty() {
    let ask = |text: &str| {
        request("/api/translate")
            .method("POST")
            .header(header::CONTENT_TYPE, "application/json")
            .body(Body::from(json!({ "text": text }).to_string()))
            .unwrap()
    };
    assert!(send(ask("halo")).await.1.contains("id:halo"));
    assert_eq!(send(ask(" ")).await.0, StatusCode::BAD_REQUEST);
}

#[tokio::test]
async fn another_host_name_is_refused() {
    let stranger = Request::builder()
        .uri("/api/home")
        .header(header::HOST, "evil.test")
        .body(Body::empty())
        .unwrap();
    assert_eq!(send(stranger).await.0, StatusCode::FORBIDDEN);
}
