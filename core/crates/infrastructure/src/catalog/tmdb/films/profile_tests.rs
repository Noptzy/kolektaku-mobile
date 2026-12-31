use std::sync::Arc;

use application::ports::FilmCatalog;
use domain::film::{FilmMakerKind, FilmRef};
use domain::media::{FactKind, ProfileFact};

use crate::catalog::tmdb::{DEFAULTS, TmdbClient};
use crate::config::{CatalogKeys, CatalogService};
use crate::http::{FakeHttp, HttpRequest, HttpResponse};

const PERSON_ID: &str = r#"{"id":59410,"name":"Bob Odenkirk","biography":"","birthday":"1962-10-22",
    "deathday":null,"place_of_birth":"Berwyn, Illinois, USA","known_for_department":"Acting",
    "profile_path":"/bob.jpg","homepage":null,"external_ids":{"imdb_id":"nm0644022"},
    "combined_credits":{"cast":[
    {"id":60059,"media_type":"tv","name":"Tanya Saul","original_name":"Better Call Saul","original_language":"en",
     "poster_path":"/s.jpg","character":"Jimmy McGill","first_air_date":"2015-02-08","genre_ids":[80]},
    {"id":1,"media_type":"tv","name":"Obrolan","original_language":"en","poster_path":"/t.jpg","genre_ids":[10767]},
    {"id":2,"media_type":"movie","title":"Tanpa gambar","original_language":"en"},
    {"id":3,"media_type":"movie","title":"Parasit","original_language":"ko","poster_path":"/p.jpg","character":" "}],
    "crew":[
    {"id":60059,"media_type":"tv","name":"Tanya Saul","original_name":"Better Call Saul","original_language":"en",
     "poster_path":"/s.jpg","job":"Producer"}]}}"#;
const PERSON_EN: &str = r#"{"id":59410,"name":"Bob Odenkirk","biography":"American actor.",
    "combined_credits":{"cast":[{"id":3,"media_type":"movie","title":"Parasite"}]}}"#;
const FIRM: &str = r#"{"id":49,"name":"HBO","logo_path":"/hbo.png","headquarters":"New York City, New York",
    "homepage":"https://hbo.test"}"#;
const SHOWS: &str = r#"{"page":1,"total_pages":1,"results":[
    {"id":1399,"name":"Game of Thrones","original_name":"Game of Thrones","original_language":"en"}]}"#;

fn client(answer: fn(&str) -> &'static str) -> (TmdbClient, Arc<FakeHttp>) {
    let http = Arc::new(FakeHttp::replying(move |request: &HttpRequest| {
        Ok(HttpResponse::new(200, answer(&request.url)))
    }));
    let keys = Arc::new(CatalogKeys::default());
    keys.set(CatalogService::Tmdb, Some("kunci-uji"));
    let client = TmdbClient::new(http.clone(), keys, DEFAULTS.settings());
    (client, http)
}

fn fact(kind: FactKind, value: &str) -> ProfileFact {
    ProfileFact {
        kind,
        value: value.into(),
    }
}

#[tokio::test]
async fn a_person_shows_their_films_once_with_the_part_and_the_job() {
    let (films, _) = client(|url| match url.contains("language=en-US") {
        true => PERSON_EN,
        false => PERSON_ID,
    });
    let person = films.maker(FilmMakerKind::Person, 59410).await.unwrap();
    assert_eq!(person.name, "Bob Odenkirk");
    assert_eq!(person.about, "American actor.");
    assert!(person.image_url.unwrap().ends_with("/h632/bob.jpg"));
    assert_eq!(
        person.facts,
        [
            fact(FactKind::Occupations, "Acting"),
            fact(FactKind::Birthday, "1962-10-22"),
            fact(FactKind::HomeTown, "Berwyn, Illinois, USA"),
        ]
    );
    assert_eq!(person.links[0].url, "https://www.imdb.com/name/nm0644022/");
    assert_eq!(person.works.len(), 2);
    let saul = &person.works[0];
    assert_eq!(saul.card.title, "Better Call Saul");
    assert_eq!(saul.card.reference, FilmRef::series(60059));
    assert_eq!(saul.part.as_deref(), Some("Jimmy McGill"));
    assert_eq!(saul.job.as_deref(), Some("Producer"));
    assert_eq!(person.works[1].card.title, "Parasite");
    assert_eq!(person.works[1].part, None);
}

fn firm_answer(url: &str) -> &'static str {
    match url.contains("/discover/") {
        true => SHOWS,
        false => FIRM,
    }
}

#[tokio::test]
async fn a_network_lists_its_series_only() {
    let (films, http) = client(firm_answer);
    let firm = films.maker(FilmMakerKind::Network, 49).await.unwrap();
    assert_eq!(firm.name, "HBO");
    assert_eq!(firm.facts[0], fact(FactKind::StudioType, "network"));
    assert_eq!(
        firm.facts[1],
        fact(FactKind::Headquarters, "New York City, New York")
    );
    assert_eq!(firm.works.len(), 1);
    let asked: Vec<String> = http.requests().into_iter().map(|one| one.url).collect();
    assert_eq!(asked.len(), 2);
    assert!(asked.iter().any(|url| url.contains("/3/network/49")));
    assert!(asked.iter().any(|url| url.contains("with_networks=49")));
}

#[tokio::test]
async fn a_studio_lists_its_films_and_series() {
    let (films, http) = client(firm_answer);
    let firm = films.maker(FilmMakerKind::Studio, 81).await.unwrap();
    assert_eq!(firm.facts[0], fact(FactKind::StudioType, "studio"));
    let kinds: Vec<_> = firm.works.iter().map(|one| one.card.reference).collect();
    assert_eq!(kinds, [FilmRef::movie(1399), FilmRef::series(1399)]);
    let asked = http.requests();
    assert!(
        asked
            .iter()
            .any(|one| one.url.contains("with_companies=81"))
    );
}
