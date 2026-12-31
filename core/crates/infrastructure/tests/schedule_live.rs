use std::sync::Arc;
use std::time::{Duration, Instant};

use application::ports::{AiringCalendar, Clock, TitleArtSource};
use domain::film::FilmRef;
use domain::media::{MediaId, TitleTarget};
use domain::schedule::AirSpan;
use infrastructure::catalog::access::CatalogAccess;
use infrastructure::catalog::anilist::AniListCatalog;
use infrastructure::catalog::blended::CatalogExtras;
use infrastructure::catalog::memory::CatalogMemory;
use infrastructure::clock::SystemClock;
use infrastructure::config::CatalogService;
use infrastructure::http::{HttpClient, ReqwestClient, ResponseCache};
use infrastructure::storage::Database;

const DAY: u64 = 86_400;

fn extras(http: Arc<dyn HttpClient>, clock: Arc<dyn Clock>) -> CatalogExtras {
    let access = CatalogAccess::new(http.clone(), http.clone(), &[]);
    let key = std::env::var("TMDB_KEY").unwrap_or_default();
    access.keys.set(CatalogService::Tmdb, Some(&key));
    let cache = ResponseCache::in_database(Database::in_memory().unwrap(), "live", clock, 500);
    let memory = CatalogMemory::new(Arc::new(cache));
    CatalogExtras::new(access.tmdb, access.mal, http, memory)
}

#[tokio::test(flavor = "multi_thread")]
#[ignore = "talks to the real catalogs, needs TMDB_KEY"]
async fn the_real_calendars_and_pictures_answer() {
    let clock: Arc<dyn Clock> = Arc::new(SystemClock);
    let http: Arc<dyn HttpClient> = Arc::new(ReqwestClient::new(Duration::from_secs(20)).unwrap());
    let today = clock.now_secs() / DAY * DAY;
    let span = AirSpan::new(today - DAY, today + 8 * DAY).unwrap();
    let extras = extras(http.clone(), clock.clone());
    let anime = AniListCatalog::new(http, clock);
    let calendars: [(&str, &dyn AiringCalendar); 2] = [("anime", &anime), ("film", &extras)];
    for (name, calendar) in calendars {
        let started = Instant::now();
        let found = calendar.airings(span).await.unwrap();
        let numbered = found.iter().filter(|one| one.episode.is_some()).count();
        println!(
            "{name}: {} ({numbered}) {:?}",
            found.len(),
            started.elapsed()
        );
        for title in found.iter().take(12) {
            println!("  {} {:?} {:?}", title.title, title.season, title.episode);
        }
        assert!(!found.is_empty());
    }
    let one_piece = TitleTarget::Anime(MediaId::new(21).unwrap());
    for target in [one_piece, TitleTarget::Film(FilmRef::movie(693_134))] {
        let art = extras.art(target).await.unwrap();
        println!(
            "{target:?} {:?} {} {}",
            art.logo,
            art.wides.len(),
            art.posters.len()
        );
        assert!(art.logo.is_some());
    }
}
