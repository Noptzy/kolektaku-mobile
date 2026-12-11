use std::sync::Arc;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::time::{Duration, Instant};

use application::catalog::{HomePart, HomeParts};
use application::ports::{BoxFuture, Clock};
use domain::error::SourceError;
use domain::media::MediaKind;
use infrastructure::catalog::anilist::{AniListCatalog, catalog_cost};
use infrastructure::clock::SystemClock;
use infrastructure::config::merge;
use infrastructure::http::{
    HttpClient, HttpRequest, HttpResponse, RateLimitSettings, RateLimitedClient, ReqwestClient,
    ResponseCache, SystemPause,
};
use infrastructure::sources::registry::{SourceEnv, SourceRegistry, all_defaults};
use infrastructure::storage::{Database, SqliteHomeSnapshots};

const PART_LIMIT: Duration = Duration::from_secs(20);
const COLD_RATE_LIMITS: usize = 1;
const CATALOG_HOST: &str = "graphql.anilist.co";

#[derive(Default)]
struct Tally {
    catalog: AtomicUsize,
    home_lists: AtomicUsize,
    rate_limited: AtomicUsize,
}

struct Counting {
    inner: Arc<dyn HttpClient>,
    tally: Arc<Tally>,
}

impl HttpClient for Counting {
    fn send(&self, request: HttpRequest) -> BoxFuture<'_, Result<HttpResponse, SourceError>> {
        Box::pin(async move {
            let to_catalog = request.url.contains(CATALOG_HOST);
            let lists = request
                .body
                .as_deref()
                .unwrap_or_default()
                .contains("HomeLists");
            let answer = self.inner.send(request).await;
            if to_catalog {
                self.tally.catalog.fetch_add(1, Ordering::SeqCst);
                if lists {
                    self.tally.home_lists.fetch_add(1, Ordering::SeqCst);
                }
                if matches!(&answer, Ok(response) if response.status == 429) {
                    self.tally.rate_limited.fetch_add(1, Ordering::SeqCst);
                }
            }
            answer
        })
    }
}

type Parts = HomeParts<AniListCatalog, SqliteHomeSnapshots>;

struct Shared {
    catalog: Arc<AniListCatalog>,
    registry: SourceRegistry,
    clock: Arc<dyn Clock>,
}

fn shared(tally: &Arc<Tally>) -> Shared {
    let transport: Arc<dyn HttpClient> = Arc::new(ReqwestClient::standard().unwrap());
    let counted: Arc<dyn HttpClient> = Arc::new(Counting {
        inner: transport.clone(),
        tally: tally.clone(),
    });
    let limited: Arc<dyn HttpClient> = Arc::new(
        RateLimitedClient::new(counted, Arc::new(SystemPause), RateLimitSettings::default())
            .with_cost(catalog_cost),
    );
    let clock: Arc<dyn Clock> = Arc::new(SystemClock);
    let env = SourceEnv {
        http: transport,
        clock: clock.clone(),
    };
    let titles = Arc::new(ResponseCache::in_database(
        Database::in_memory().unwrap(),
        "titles",
        clock.clone(),
        3_000,
    ));
    Shared {
        catalog: Arc::new(AniListCatalog::new(limited, clock.clone()).with_title_cache(titles)),
        registry: SourceRegistry::build(&env, &merge(&all_defaults(), None).settings),
        clock,
    }
}

fn parts_for(kind: MediaKind, shared: &Shared, snapshots: &Arc<SqliteHomeSnapshots>) -> Parts {
    HomeParts::new(
        shared.catalog.clone(),
        shared.registry.for_kind(kind),
        snapshots.clone(),
        shared.clock.clone(),
    )
}

async fn run_all(
    shared: &Shared,
    snapshots: &Arc<SqliteHomeSnapshots>,
    parts: &[HomePart],
    label: &str,
) -> (Duration, Duration) {
    let started = Instant::now();
    let mut jobs = Vec::new();
    for kind in [MediaKind::Anime, MediaKind::Manga, MediaKind::Novel] {
        let home = Arc::new(parts_for(kind, shared, snapshots));
        for part in parts.iter().copied() {
            let home = home.clone();
            jobs.push(tokio::spawn(async move {
                let outcome = home.refresh(kind, part, true).await;
                (kind, part, started.elapsed(), outcome)
            }));
        }
    }
    let mut slowest_list = Duration::ZERO;
    let mut slowest_latest = Duration::ZERO;
    for job in jobs {
        let (kind, part, took, outcome) = job.await.unwrap();
        let cards: usize = outcome
            .as_ref()
            .map(|found| {
                found
                    .sections
                    .iter()
                    .map(|section| section.cards.len())
                    .sum()
            })
            .unwrap_or(0);
        println!(
            "{label} {kind:?} {part:?}: {:.1} s, {cards} cards, ok = {}",
            took.as_secs_f32(),
            outcome.is_ok()
        );
        if part == HomePart::Latest {
            slowest_latest = slowest_latest.max(took);
        } else {
            slowest_list = slowest_list.max(took);
        }
    }
    (slowest_list, slowest_latest)
}

fn counts(tally: &Tally) -> (usize, usize, usize) {
    (
        tally.catalog.load(Ordering::SeqCst),
        tally.home_lists.load(Ordering::SeqCst),
        tally.rate_limited.load(Ordering::SeqCst),
    )
}

#[tokio::test(flavor = "multi_thread")]
#[ignore]
async fn a_cold_home_screen_stays_under_the_catalog_limit() {
    let tally = Arc::new(Tally::default());
    let shared = shared(&tally);
    let snapshots = Arc::new(SqliteHomeSnapshots::new(Database::in_memory().unwrap()));
    let (lists, cold_latest) = run_all(&shared, &snapshots, &HomePart::ALL, "cold").await;
    let (catalog, home_lists, rate_limited) = counts(&tally);
    println!(
        "cold: catalog requests {catalog}, home list requests {home_lists}, rate limited {rate_limited}, lists {:.1} s, latest {:.1} s",
        lists.as_secs_f32(),
        cold_latest.as_secs_f32()
    );
    let (_, warm_latest) = run_all(&shared, &snapshots, &[HomePart::Latest], "warm").await;
    let (catalog_after, _, rate_limited_after) = counts(&tally);
    println!(
        "warm: catalog requests {}, rate limited {}, latest {:.1} s",
        catalog_after - catalog,
        rate_limited_after - rate_limited,
        warm_latest.as_secs_f32()
    );
    assert!(
        rate_limited <= COLD_RATE_LIMITS,
        "cold start hit {rate_limited} limits"
    );
    assert_eq!(
        rate_limited_after, rate_limited,
        "a warm refresh hit the limit"
    );
    assert_eq!(catalog_after, catalog, "a warm refresh asked the catalog");
    assert_eq!(home_lists, 5);
    assert!(lists <= PART_LIMIT, "list parts took {lists:?}");
    assert!(
        warm_latest <= PART_LIMIT,
        "warm latest took {warm_latest:?}"
    );
}
