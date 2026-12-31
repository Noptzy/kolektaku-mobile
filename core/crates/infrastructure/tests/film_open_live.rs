use std::sync::Arc;

use application::film::OpenFilm;
use domain::film::{FilmRef, FilmTarget};
use infrastructure::http::{HttpClient, ReqwestClient};
use infrastructure::sources::film_players;

#[tokio::test]
#[ignore]
async fn popular_films_open_on_the_best_player() {
    rustls::crypto::ring::default_provider()
        .install_default()
        .ok();
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::standard().unwrap());
    let films = OpenFilm::new(film_players(&http, &[]));
    for film in [569_094, 299_534, 652] {
        let target = FilmTarget::new(FilmRef::movie(film), None).unwrap();
        let answer = films.execute(target, 0).await;
        println!("{film} {:?}", answer.map(|one| one.page.allowed_hosts));
        for player in film_players(&http, &[]) {
            let own = player.open(target).await.map(|one| one.page.allowed_hosts);
            println!("  satu {own:?}");
        }
    }
}
