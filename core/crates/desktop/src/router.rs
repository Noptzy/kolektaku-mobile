use std::path::Path as FilePath;
use std::sync::Arc;

use axum::extract::{Path, Query, State};
use axum::http::header;
use axum::response::{Html, IntoResponse, Response};
use axum::routing::get;
use axum::{Json, Router, middleware};
use serde::Deserialize;
use serde_json::{Value, json};
use tower_http::services::ServeDir;

use crate::answers::{Problem, bad_request};
use crate::guard::only_local;
use crate::library::{EpisodeWish, Library};
use crate::player_page::{player_html, player_policy};
use crate::views;

type Shelf = State<Arc<dyn Library>>;

const LONGEST_TEXT: usize = 5_000;

#[derive(Deserialize)]
struct Search {
    #[serde(default)]
    q: String,
}

#[derive(Deserialize)]
struct Text {
    text: String,
}

#[derive(Deserialize)]
struct Episode {
    anime: u64,
    episode: f64,
    #[serde(default)]
    voice: String,
}

impl Episode {
    fn wish(&self) -> EpisodeWish {
        EpisodeWish {
            anime: self.anime,
            episode: self.episode,
            dubbed: self.voice == "dub",
        }
    }
}

async fn home(State(library): Shelf) -> Result<Json<Value>, Problem> {
    Ok(Json(views::sections(&library.home().await?)))
}

async fn search(
    State(library): Shelf,
    Query(search): Query<Search>,
) -> Result<Json<Value>, Problem> {
    let query = search.q.trim();
    if query.is_empty() {
        return Ok(Json(json!([])));
    }
    let found = library.search(query.to_string()).await?;
    Ok(Json(json!(views::cards(&found))))
}

async fn anime(State(library): Shelf, Path(id): Path<u64>) -> Result<Json<Value>, Problem> {
    Ok(Json(views::detail(&library.anime(id).await?)))
}

async fn translate(State(library): Shelf, Json(wish): Json<Text>) -> Result<Response, Problem> {
    if wish.text.trim().is_empty() || wish.text.len() > LONGEST_TEXT {
        return Ok(bad_request());
    }
    let text = library.translate(wish.text).await?;
    Ok(Json(json!({ "text": text })).into_response())
}

async fn stream(
    State(library): Shelf,
    Query(episode): Query<Episode>,
) -> Result<Json<Value>, Problem> {
    let wish = episode.wish();
    library.stream(wish).await?;
    let voice = if wish.dubbed { "dub" } else { "sub" };
    let player = format!(
        "/player?anime={}&episode={}&voice={voice}",
        wish.anime, wish.episode
    );
    Ok(Json(json!({ "player": player })))
}

async fn player(
    State(library): Shelf,
    Query(episode): Query<Episode>,
) -> Result<Response, Problem> {
    let playback = library.stream(episode.wish()).await?;
    let policy = [(header::CONTENT_SECURITY_POLICY, player_policy(&playback))];
    Ok((policy, Html(player_html(&playback))).into_response())
}

pub fn router(library: Arc<dyn Library>, web: &FilePath) -> Router {
    Router::new()
        .route("/api/home", get(home))
        .route("/api/search", get(search))
        .route("/api/anime/{id}", get(anime))
        .route("/api/translate", axum::routing::post(translate))
        .route("/api/stream", get(stream))
        .route("/player", get(player))
        .fallback_service(ServeDir::new(web))
        .layer(middleware::from_fn(only_local))
        .with_state(library)
}
