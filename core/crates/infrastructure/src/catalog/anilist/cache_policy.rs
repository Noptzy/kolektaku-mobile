use crate::http::{HttpMethod, HttpRequest};

const LIST_TTL_SECS: u64 = 30 * 60;
const DETAIL_TTL_SECS: u64 = 60 * 60;
const DETAIL_MARK: &str = "Media(id: $id";
const HOUR_SECS: u64 = 60 * 60;
const SEASON_CHAIN_MARK: &str = "query SeasonChain(";
const SEASON_CHAIN_TTL_SECS: u64 = 24 * HOUR_SECS;
const HOME_LISTS_MARK: &str = "query HomeLists(";
const HOME_LIST_TTLS: [(&str, u64); 7] = [
    ("newThisWeek: Page(", 6 * HOUR_SECS),
    ("finishedThisWeek: Page(", 6 * HOUR_SECS),
    ("returning: Page(", 6 * HOUR_SECS),
    ("trending: Page(", 12 * HOUR_SECS),
    ("topRated: Page(", 12 * HOUR_SECS),
    ("popular: Page(", 12 * HOUR_SECS),
    ("seasonal: Page(", 24 * HOUR_SECS),
];

fn home_lists_ttl(body: &str) -> Option<u64> {
    HOME_LIST_TTLS
        .iter()
        .filter(|(mark, _)| body.contains(mark))
        .map(|(_, ttl)| *ttl)
        .min()
}

pub fn catalog_ttl(request: &HttpRequest) -> Option<u64> {
    if request.method != HttpMethod::Post {
        return None;
    }
    let body = request.body.as_deref()?;
    if body.contains(HOME_LISTS_MARK) {
        return home_lists_ttl(body).or(Some(LIST_TTL_SECS));
    }
    if body.contains(SEASON_CHAIN_MARK) {
        return Some(SEASON_CHAIN_TTL_SECS);
    }
    Some(if body.contains(DETAIL_MARK) {
        DETAIL_TTL_SECS
    } else {
        LIST_TTL_SECS
    })
}

pub fn catalog_refetch(request: &HttpRequest) -> Option<u64> {
    catalog_ttl(request).map(|_| 0)
}

#[cfg(test)]
mod tests {
    use serde_json::json;

    use domain::media::{MediaKind, MediaListKind};

    use super::*;
    use crate::catalog::anilist::grouped_lists::grouped_lists;
    use crate::catalog::anilist::queries::{detail_query, list_query};

    fn post(query: String) -> HttpRequest {
        HttpRequest::post_json(
            "https://graphql.test",
            json!({ "query": query, "variables": {} }).to_string(),
        )
    }

    #[test]
    fn lists_are_kept_for_half_an_hour() {
        assert_eq!(
            catalog_ttl(&post(list_query(false, false))),
            Some(LIST_TTL_SECS)
        );
    }

    #[test]
    fn a_detail_page_is_kept_for_an_hour() {
        assert_eq!(catalog_ttl(&post(detail_query())), Some(DETAIL_TTL_SECS));
    }

    fn grouped(kind: MediaKind, lists: &[MediaListKind]) -> HttpRequest {
        let grouped = grouped_lists(kind, lists, 1_791_201_600, "ANIME");
        post(grouped.query)
    }

    #[test]
    fn the_top_of_the_home_screen_is_kept_six_hours() {
        let lists = [
            MediaListKind::Trending,
            MediaListKind::TopRated,
            MediaListKind::NewThisWeek,
            MediaListKind::FinishedThisWeek,
            MediaListKind::Returning,
        ];
        let request = grouped(MediaKind::Anime, &lists);
        assert_eq!(catalog_ttl(&request), Some(6 * HOUR_SECS));
    }

    #[test]
    fn the_rest_of_the_home_screen_is_kept_twelve_hours() {
        let lists = [MediaListKind::Seasonal, MediaListKind::Popular];
        let request = grouped(MediaKind::Anime, &lists);
        assert_eq!(catalog_ttl(&request), Some(12 * HOUR_SECS));
    }

    #[test]
    fn the_seasons_of_a_title_are_kept_a_day() {
        let request = post("\nquery SeasonChain($ids: [Int]) { x }".into());
        assert_eq!(catalog_ttl(&request), Some(24 * HOUR_SECS));
    }

    #[test]
    fn the_season_alone_is_kept_a_day() {
        let request = grouped(MediaKind::Anime, &[MediaListKind::Seasonal]);
        assert_eq!(catalog_ttl(&request), Some(24 * HOUR_SECS));
    }

    #[test]
    fn a_forced_refresh_never_trusts_a_stored_answer_but_still_keeps_one() {
        assert_eq!(catalog_refetch(&post(list_query(false, false))), Some(0));
        assert_eq!(catalog_refetch(&HttpRequest::get("https://x.test")), None);
    }

    #[test]
    fn plain_page_requests_are_never_cached() {
        assert_eq!(catalog_ttl(&HttpRequest::get("https://x.test")), None);
    }

    #[test]
    fn a_post_without_a_body_is_not_cached() {
        let mut request = HttpRequest::get("https://x.test");
        request.method = HttpMethod::Post;
        assert_eq!(catalog_ttl(&request), None);
    }
}
