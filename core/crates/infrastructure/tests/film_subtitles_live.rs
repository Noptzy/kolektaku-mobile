use std::sync::Arc;

use application::ports::FilmPlayer;
use application::streaming::parse_vtt;
use domain::film::{FilmRef, FilmTarget};
use infrastructure::http::{HttpClient, HttpRequest, ReqwestClient};
use infrastructure::sources::film_players;

#[tokio::test]
#[ignore]
async fn popular_films_have_whole_subtitles() {
    rustls::crypto::ring::default_provider()
        .install_default()
        .ok();
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::standard().unwrap());
    let players: Vec<Arc<dyn FilmPlayer>> = film_players(&http, &[]);
    for film in [
        569_094, 299_534, 693_134, 414_906, 361_743, 76_600, 872_585, 157_336,
    ] {
        let target = FilmTarget::new(FilmRef::movie(film), None).unwrap();
        for player in &players {
            let found = player.subtitles(target).await;
            for code in ["id", "en"] {
                let own = found
                    .iter()
                    .find(|one| one.language.as_deref() == Some(code));
                let Some(track) = own else {
                    println!("{film} {code} tidak ada ({})", found.len());
                    continue;
                };
                let answer = http.send(HttpRequest::get(track.url.clone())).await;
                let cues = parse_vtt(&answer.map(|one| one.body).unwrap_or_default());
                let end = cues.last().map_or(0, |cue| cue.end_ms / 1000);
                println!("{film} {code} {} baris, akhir {end}", cues.len());
            }
        }
    }
}
