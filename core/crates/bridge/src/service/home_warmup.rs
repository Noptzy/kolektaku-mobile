use application::catalog::HomePart;
use application::ports::MetadataCatalog;

use super::home::refresh;
use crate::dto::home::HomePartDto;
use crate::dto::media::MediaKindDto;
use crate::state::AppState;

const WARM_KINDS: [MediaKindDto; 2] = [MediaKindDto::Anime, MediaKindDto::Manga];

fn part_dto(part: HomePart) -> HomePartDto {
    match part {
        HomePart::Top => HomePartDto::Top,
        HomePart::Rest => HomePartDto::Rest,
        HomePart::Latest => HomePartDto::Latest,
    }
}

pub fn warm_home<C: MetadataCatalog + 'static>(state: &'static AppState<C>) {
    for kind in WARM_KINDS {
        for part in HomePart::ALL {
            tokio::spawn(async move {
                let _ = refresh(state, kind, part_dto(part), false).await;
            });
        }
    }
}
