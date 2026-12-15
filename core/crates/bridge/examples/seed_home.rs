use std::time::Instant;

use bridge::dto::home::HomePartDto;
use bridge::dto::media::MediaKindDto;
use bridge::service::home::refresh;
use bridge::state::build_production;
use infrastructure::storage::{Database, export_home_seed};

const KINDS: [MediaKindDto; 2] = [MediaKindDto::Anime, MediaKindDto::Manga];
const PARTS: [HomePartDto; 3] = [HomePartDto::Top, HomePartDto::Rest, HomePartDto::Latest];
const SEED: &str = "crates/infrastructure/src/config/seed/home.json";

#[tokio::main(flavor = "multi_thread", worker_threads = 4)]
async fn main() {
    let folder = std::env::temp_dir().join(format!("kolektaku-seed-{}", std::process::id()));
    let _ = std::fs::remove_dir_all(&folder);
    std::fs::create_dir_all(&folder).expect("a scratch folder");
    let state = build_production(&folder).await.expect("the core starts");
    for kind in KINDS {
        for part in PARTS {
            let started = Instant::now();
            let outcome = refresh(&state, kind, part, true).await;
            println!(
                "{kind:?} {part:?}: {} in {:.1}s",
                outcome.map_or_else(|error| error.detail, |_| "ok".into()),
                started.elapsed().as_secs_f64()
            );
        }
    }
    let database = Database::open(&folder.join("kolektaku.db")).expect("the database");
    let seed = export_home_seed(&database).await.expect("the home rows");
    let target = std::env::args().nth(1).unwrap_or_else(|| SEED.to_string());
    std::fs::write(&target, &seed).expect("the seed file");
    println!("wrote {} bytes to {target}", seed.len());
}
