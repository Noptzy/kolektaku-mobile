use domain::media::{MediaStanding, StandingBoard};

use crate::catalog::anilist::schema::{RawRanking, RawTag};

const PROUD_PLACE: u32 = 100;
const MOST_THEMES: usize = 6;

fn weight(raw: &RawRanking) -> (u8, u32) {
    let all_time = raw.all_time == Some(true);
    let tier = match raw.season {
        _ if all_time && raw.rank <= PROUD_PLACE => 0,
        None if !all_time => 1,
        Some(_) => 2,
        None => 3,
    };
    (tier, raw.rank)
}

pub fn best_standing(raw: Option<Vec<RawRanking>>) -> Option<MediaStanding> {
    let best = raw?.into_iter().min_by_key(weight)?;
    let whole_time = best.all_time == Some(true);
    Some(MediaStanding {
        place: best.rank,
        board: match best.kind.as_deref()? {
            "POPULAR" => StandingBoard::Popular,
            "RATED" => StandingBoard::Rated,
            _ => return None,
        },
        season: best.season.filter(|_| !whole_time),
        year: best.year.filter(|_| !whole_time),
    })
}

pub fn themes_of(raw: Option<Vec<RawTag>>) -> Vec<String> {
    let mut tags = raw.unwrap_or_default();
    tags.retain(RawTag::is_safe);
    tags.sort_by_key(|tag| std::cmp::Reverse(tag.rank));
    tags.into_iter()
        .map(|tag| tag.name)
        .take(MOST_THEMES)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn standing(json: &str) -> Option<MediaStanding> {
        best_standing(serde_json::from_str(json).unwrap())
    }

    #[test]
    fn a_proud_place_of_all_time_beats_a_better_place_of_one_year() {
        let best = standing(
            r#"[{"rank":1,"type":"RATED","allTime":false,"year":2002},
            {"rank":12,"type":"POPULAR","allTime":true}]"#,
        );
        let best = best.unwrap();
        assert_eq!((best.place, best.board), (12, StandingBoard::Popular));
        assert_eq!(best.year, None);
    }

    #[test]
    fn a_low_place_of_all_time_gives_way_to_the_year_then_the_season() {
        let year = standing(
            r#"[{"rank":640,"type":"RATED","allTime":true},
            {"rank":3,"type":"RATED","allTime":false,"season":"FALL","year":2026},
            {"rank":9,"type":"POPULAR","allTime":false,"year":2026}]"#,
        );
        assert_eq!(year.unwrap().place, 9);
        let season = standing(
            r#"[{"rank":640,"type":"RATED","allTime":true},
            {"rank":3,"type":"RATED","allTime":false,"season":"FALL","year":2026}]"#,
        );
        assert_eq!(season.unwrap().season.as_deref(), Some("FALL"));
    }

    #[test]
    fn no_ranking_means_no_standing() {
        assert_eq!(standing("[]"), None);
        assert_eq!(best_standing(None), None);
    }

    #[test]
    fn themes_skip_spoilers_and_adult_tags_and_keep_the_strongest_first() {
        let tags = r#"[{"name":"Pirates","rank":80},{"name":"Travel","rank":95},
            {"name":"Tragedy","rank":99,"isMediaSpoiler":true},
            {"name":"Twist","rank":99,"isGeneralSpoiler":true},
            {"name":"Nudity","rank":99,"isAdult":true}]"#;
        let themes = themes_of(serde_json::from_str(tags).unwrap());
        assert_eq!(themes, vec!["Travel", "Pirates"]);
    }
}
