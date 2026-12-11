use application::catalog::HomePart;
use application::ports::MetadataCatalog;

use super::home::refresh;
use crate::dto::home::HomePartDto;
use crate::dto::media::MediaKindDto;
use crate::state::AppState;

const WARM_KINDS: [MediaKindDto; 2] = [MediaKindDto::Anime, MediaKindDto::Manga];
const LIST_PARTS: [HomePartDto; 2] = [HomePartDto::Top, HomePartDto::Rest];

pub fn part_dto(part: HomePart) -> HomePartDto {
    match part {
        HomePart::Top => HomePartDto::Top,
        HomePart::Rest => HomePartDto::Rest,
        HomePart::Latest => HomePartDto::Latest,
    }
}

async fn warm_in_order<C: MetadataCatalog + 'static>(state: &'static AppState<C>) {
    let mut lists = Vec::new();
    for kind in WARM_KINDS {
        for part in LIST_PARTS {
            lists.push(tokio::spawn(async move {
                let _ = refresh(state, kind, part, false).await;
            }));
        }
    }
    for list in lists {
        let _ = list.await;
    }
    for kind in WARM_KINDS {
        let _ = refresh(state, kind, HomePartDto::Latest, false).await;
    }
}

pub fn warm_home<C: MetadataCatalog + 'static>(state: &'static AppState<C>) {
    tokio::spawn(warm_in_order(state));
}
