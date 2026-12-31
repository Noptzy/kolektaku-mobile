use domain::error::SourceError;
use domain::media::{MediaKind, MediaListKind};

use super::MediaCard;
use super::home_part::HomePart;
use super::home_section::{HomeSection, HomeSectionId};
use crate::ports::MetadataCatalog;

pub fn lists_of(kind: MediaKind, part: HomePart) -> Vec<MediaListKind> {
    use MediaListKind::{
        FinishedThisWeek, NewThisWeek, Popular, Returning, Seasonal, TopRated, Trending,
    };
    match (kind, part) {
        (MediaKind::Anime, HomePart::Top) => {
            vec![Trending, TopRated, NewThisWeek, FinishedThisWeek, Returning]
        }
        (MediaKind::Anime, HomePart::Rest) => vec![Seasonal, Popular],
        (MediaKind::Manga, HomePart::Top) => {
            vec![Trending, TopRated, NewThisWeek, FinishedThisWeek]
        }
        (MediaKind::Manga, HomePart::Rest) => vec![Popular],
        (MediaKind::Novel, HomePart::Top) => vec![Trending, Popular],
        _ => Vec::new(),
    }
}

fn section_of(list: MediaListKind) -> HomeSectionId {
    match list {
        MediaListKind::Trending => HomeSectionId::Trending,
        MediaListKind::Seasonal => HomeSectionId::Seasonal,
        MediaListKind::Popular => HomeSectionId::Popular,
        MediaListKind::TopRated => HomeSectionId::TopRated,
        MediaListKind::NewThisWeek => HomeSectionId::NewThisWeek,
        MediaListKind::FinishedThisWeek => HomeSectionId::FinishedThisWeek,
        MediaListKind::Returning => HomeSectionId::Returning,
    }
}

pub async fn catalog_part<C: MetadataCatalog>(
    catalog: &C,
    kind: MediaKind,
    part: HomePart,
) -> Result<Vec<HomeSection>, SourceError> {
    let lists = lists_of(kind, part);
    if lists.is_empty() {
        return Ok(Vec::new());
    }
    let pages = catalog.lists(kind, &lists).await?;
    let mut sections: Vec<HomeSection> = lists
        .iter()
        .zip(pages)
        .filter_map(|(list, page)| {
            let id = section_of(*list);
            let cards: Vec<MediaCard> = page.items.into_iter().map(MediaCard::of_media).collect();
            (!(id.is_weekly() && cards.is_empty())).then_some(HomeSection { id, cards })
        })
        .collect();
    sections.sort_by_key(|section| section.id as u8);
    Ok(sections)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn the_hero_and_top_ten_lists_are_on_top() {
        let top = lists_of(MediaKind::Anime, HomePart::Top);
        assert!(top.contains(&MediaListKind::Trending));
        assert!(top.contains(&MediaListKind::Returning));
        assert!(!top.contains(&MediaListKind::Popular));
    }

    #[test]
    fn every_old_home_list_belongs_to_exactly_one_part() {
        for kind in [MediaKind::Anime, MediaKind::Manga, MediaKind::Novel] {
            let mut all: Vec<MediaListKind> = HomePart::ALL
                .iter()
                .flat_map(|part| lists_of(kind, *part))
                .collect();
            let count = all.len();
            all.sort_by_key(|list| section_of(*list) as u8);
            all.dedup();
            assert_eq!(all.len(), count, "{kind:?}");
        }
    }

    #[test]
    fn the_latest_part_never_asks_the_catalog_for_lists() {
        for kind in [MediaKind::Anime, MediaKind::Manga, MediaKind::Novel] {
            assert!(lists_of(kind, HomePart::Latest).is_empty());
        }
    }

    #[test]
    fn comics_have_no_season() {
        let all: Vec<MediaListKind> = HomePart::ALL
            .iter()
            .flat_map(|part| lists_of(MediaKind::Manga, *part))
            .collect();
        assert!(!all.contains(&MediaListKind::Seasonal));
    }
}
