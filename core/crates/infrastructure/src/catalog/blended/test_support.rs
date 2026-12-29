use std::sync::Arc;

use application::testing::FakeClock;

use super::{BlendedCatalog, CatalogExtras};
use crate::catalog::access::CatalogAccess;
use crate::catalog::anilist::AniListCatalog;
use crate::catalog::memory::CatalogMemory;
use crate::config::CatalogService;
use crate::fixtures;
use crate::http::{FakeHttp, HttpRequest, HttpResponse, ResponseCache};
use crate::storage::Database;

pub const SHOW_DATES: &str = r#"{"mappings":{"type":"TV","themoviedb_id":"1399","mal_id":30230},
"episodes":{"1":{"airDate":"2011-04-17","image":"https://old.test/1.jpg","title":{"en":"Old One"}},
"2":{"airDate":"2011-04-24","image":"https://old.test/2.jpg","title":{"en":"Old Two"}},
"11":{"airDate":"2030-01-01","image":"https://old.test/11.jpg","title":{"en":"Old Eleven"}}}}"#;

pub fn ok(body: impl Into<String>) -> HttpResponse {
    HttpResponse::new(200, body)
}

pub fn healthy(request: &HttpRequest) -> HttpResponse {
    let url = request.url.as_str();
    if url.contains("api.ani.zip") {
        ok(SHOW_DATES)
    } else if url.contains("/season/1?") {
        ok(fixtures::tmdb("season.json"))
    } else if url.contains("/season/") {
        ok(r#"{"season_number":2,"episodes":[]}"#)
    } else if url.contains("themoviedb.org") {
        ok(fixtures::tmdb("show.json"))
    } else if url.contains("api.myanimelist.net") {
        ok(fixtures::mal_api("anime.json"))
    } else if url.contains("graphql") {
        ok(fixtures::anilist("detail-anime.json"))
    } else {
        HttpResponse::new(404, "")
    }
}

pub struct Rig {
    pub catalog: BlendedCatalog,
    pub extras: Arc<CatalogExtras>,
    pub access: CatalogAccess,
    pub http: Arc<FakeHttp>,
}

pub fn rig(reply: fn(&HttpRequest) -> HttpResponse) -> Rig {
    let http = Arc::new(FakeHttp::replying(move |request| Ok(reply(request))));
    let clock = Arc::new(FakeClock::at(1_791_201_600));
    let cache =
        ResponseCache::in_database(Database::in_memory().unwrap(), "extras", clock.clone(), 50);
    let access = CatalogAccess::new(http.clone(), http.clone(), &[]);
    let extras = Arc::new(CatalogExtras::new(
        access.tmdb.clone(),
        access.mal.clone(),
        http.clone(),
        CatalogMemory::new(Arc::new(cache)),
    ));
    let base = AniListCatalog::new(http.clone(), clock);
    Rig {
        catalog: BlendedCatalog::new(base, extras.clone()),
        extras,
        access,
        http,
    }
}

impl Rig {
    pub fn with_keys(self) -> Self {
        self.access.keys.set(CatalogService::Tmdb, Some("uji"));
        self.access.keys.set(CatalogService::Mal, Some("uji"));
        self
    }

    pub fn asked(&self, part: &str) -> usize {
        let requests = self.http.requests();
        requests.iter().filter(|one| one.url.contains(part)).count()
    }
}
