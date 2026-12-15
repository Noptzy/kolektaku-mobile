use domain::media::MediaRef;

use crate::catalog::{HomeSection, HomeSectionId};

const TOP_TEN: usize = 10;

pub fn featured_from(sections: &[HomeSection]) -> Vec<MediaRef> {
    let mut featured = Vec::new();
    for section in sections {
        let take = match section.id {
            HomeSectionId::Trending => TOP_TEN,
            HomeSectionId::TopRated
            | HomeSectionId::NewThisWeek
            | HomeSectionId::FinishedThisWeek
            | HomeSectionId::Returning => 1,
            _ => 0,
        };
        featured.extend(
            section
                .cards
                .iter()
                .take(take)
                .map(|card| card.reference.clone()),
        );
    }
    featured
}

#[cfg(test)]
mod tests {
    use domain::media::{MediaId, MediaKind, MediaSummary, MediaTitle};

    use super::*;
    use crate::catalog::MediaCard;

    fn section(id: HomeSectionId, count: u64) -> HomeSection {
        HomeSection {
            id,
            cards: (1..=count)
                .map(|n| {
                    MediaCard::of_media(MediaSummary::new(
                        MediaId::new(n).unwrap(),
                        MediaKind::Anime,
                        MediaTitle::new("x"),
                    ))
                })
                .collect(),
        }
    }

    #[test]
    fn the_top_ten_and_the_first_hero_card_of_each_week_list_are_featured() {
        let sections = [
            section(HomeSectionId::Trending, 20),
            section(HomeSectionId::TopRated, 8),
            section(HomeSectionId::NewThisWeek, 3),
            section(HomeSectionId::Popular, 20),
        ];
        assert_eq!(featured_from(&sections).len(), 12);
    }
}
