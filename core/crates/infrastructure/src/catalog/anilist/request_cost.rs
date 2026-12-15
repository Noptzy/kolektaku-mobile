use crate::http::HttpRequest;

const COUNTED_FIELDS: [&str; 5] = ["Page(", "Media(", "Staff(", "Character(", "Studio("];

pub fn catalog_cost(request: &HttpRequest) -> u32 {
    let Some(body) = request.body.as_deref() else {
        return 1;
    };
    let fields: usize = COUNTED_FIELDS
        .iter()
        .map(|field| body.matches(field).count())
        .sum();
    u32::try_from(fields).unwrap_or(u32::MAX).max(1)
}

#[cfg(test)]
mod tests {
    use domain::media::{MediaKind, MediaListKind};
    use serde_json::json;

    use super::*;
    use crate::catalog::anilist::grouped_lists::grouped_lists;
    use crate::catalog::anilist::queries::{batch_match_query, detail_query, list_query};

    fn post(query: String) -> HttpRequest {
        HttpRequest::post_json(
            "https://graphql.test",
            json!({ "query": query, "variables": {} }).to_string(),
        )
    }

    #[test]
    fn one_list_costs_one() {
        assert_eq!(catalog_cost(&post(list_query(false, false))), 1);
    }

    #[test]
    fn a_detail_costs_one() {
        assert_eq!(catalog_cost(&post(detail_query())), 1);
    }

    #[test]
    fn a_grouped_query_costs_one_per_list() {
        let lists = [MediaListKind::Seasonal, MediaListKind::Popular];
        let grouped = grouped_lists(MediaKind::Anime, &lists, 1_791_201_600, "ANIME");
        assert_eq!(catalog_cost(&post(grouped.query)), 2);
    }

    #[test]
    fn a_title_batch_costs_one_per_title() {
        assert_eq!(catalog_cost(&post(batch_match_query(15))), 15);
    }

    #[test]
    fn a_plain_get_costs_one() {
        assert_eq!(catalog_cost(&HttpRequest::get("https://x.test")), 1);
    }
}
