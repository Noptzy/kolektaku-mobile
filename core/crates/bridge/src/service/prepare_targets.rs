use application::catalog::HomePart;
use application::library::ContinueList;
use application::ports::{HomeSnapshots, MetadataCatalog};
use application::prepare::{Pick, featured_from};
use domain::library::LibraryRepository;
use domain::media::{MediaKind, MediaRef};

use crate::state::AppState;

const ALL_KINDS: [MediaKind; 3] = [MediaKind::Anime, MediaKind::Manga, MediaKind::Novel];
const FEATURED_KINDS: [MediaKind; 2] = [MediaKind::Anime, MediaKind::Manga];

pub async fn resume_picks<C: MetadataCatalog>(state: &AppState<C>) -> Vec<Pick> {
    let mut picks = Vec::new();
    for kind in ALL_KINDS {
        let list = ContinueList::new(state.library.clone()).execute(kind).await;
        picks.extend(
            list.unwrap_or_default()
                .into_iter()
                .map(|item| (kind, item.entry.media)),
        );
    }
    picks
}

pub async fn favorite_picks<C: MetadataCatalog>(state: &AppState<C>) -> Vec<Pick> {
    let mut picks = Vec::new();
    for kind in ALL_KINDS {
        let list = state.library.favorites(kind).await.unwrap_or_default();
        let known = list
            .into_iter()
            .map(|item| item.entry.media)
            .filter(|media| can_prepare(state, media));
        picks.extend(known.map(|media| (kind, media)));
    }
    picks
}

fn can_prepare<C: MetadataCatalog>(state: &AppState<C>, media: &MediaRef) -> bool {
    match media {
        MediaRef::Catalog { .. } => true,
        MediaRef::Source { source, .. } => state.directory.get(source).is_ok(),
    }
}

pub async fn featured_picks<C: MetadataCatalog>(state: &AppState<C>) -> Vec<Pick> {
    let mut picks = Vec::new();
    for kind in FEATURED_KINDS {
        let stored = state.home_snapshots.read(kind, HomePart::Top).await;
        if let Ok(Some(stored)) = stored {
            picks.extend(
                featured_from(&stored.sections)
                    .into_iter()
                    .map(|media| (kind, media)),
            );
        }
    }
    picks
}
