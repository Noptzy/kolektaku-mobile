use domain::error::SourceError;
use domain::source::Genre;

use super::listing::{parse_genres, parse_listing};
use crate::fixtures;

fn comic(title: &str, extra: &str) -> String {
    format!(r#"{{"slug":"{}","title":"{title}"{extra}}}"#, title.to_lowercase())
}

fn listing(items: &[String], per_page: u32, total: u32) -> String {
    let items = items.join(",");
    format!(r#"{{"items":[{items}],"per_page":{per_page},"total":{total}}}"#)
}

#[test]
fn reads_title_cover_and_latest_chapter() {
    let page = parse_listing(&fixtures::komiku("search.json")).unwrap();
    assert_eq!((page.items.len(), page.total_pages), (1, 1));
    let item = &page.items[0];
    assert_eq!(item.item_id.as_str(), "chainsaw-man");
    assert_eq!(item.title, "Chainsaw Man");
    assert_eq!(item.latest_label.as_deref(), Some("Chapter 232"));
    assert!(item.cover_url.as_deref().unwrap().starts_with("https://"));
}

#[test]
fn counts_the_pages_the_site_has() {
    let page = parse_listing(&fixtures::komiku("listing.json")).unwrap();
    assert!(page.items.len() > 10 && page.total_pages > 300);
    let none = parse_listing(&listing(&[], 24, 0)).unwrap();
    assert!(none.items.is_empty());
    assert_eq!(none.total_pages, 1);
}

#[test]
fn the_widest_cover_wins() {
    let cover = r#","thumbnail":{"variants":{"w96":"https://a/s","w640":"https://a/l","w320":"http://a/m"}}"#;
    let page = parse_listing(&listing(&[comic("A", cover)], 24, 1)).unwrap();
    assert_eq!(page.items[0].cover_url.as_deref(), Some("https://a/l"));
}

#[test]
fn titles_for_adults_stay_out() {
    let genre = r#","genres":[{"name":"Smut","slug":"smut"}]"#;
    let items = [
        comic("A", ""),
        comic("B", genre),
        comic("C", r#","age_rating":18"#),
        comic("D", r#","age_rating":16"#),
    ];
    let titles: Vec<String> = parse_listing(&listing(&items, 24, 4))
        .unwrap()
        .items
        .into_iter()
        .map(|item| item.title)
        .collect();
    assert_eq!(titles, vec!["A", "D"]);
}

#[test]
fn genres_appear_once_without_adult_ones() {
    let genres = parse_genres(&fixtures::komiku("listing.json")).unwrap();
    assert!(genres.len() > 60);
    assert!(genres.contains(&Genre::new("romance", "Romance")));
    let slugs: Vec<&str> = genres.iter().map(|genre| genre.slug.as_str()).collect();
    for hidden in ["adult", "smut", "romance-2"] {
        assert!(!slugs.contains(&hidden), "{hidden}");
    }
}

#[test]
fn anything_unreadable_is_a_markup_change() {
    for body in ["", "<html></html>", "{}"] {
        let result = parse_listing(body);
        assert!(matches!(result, Err(SourceError::MarkupChanged(_))));
    }
    let empty = parse_genres(&listing(&[], 24, 0));
    assert!(matches!(empty, Err(SourceError::MarkupChanged(_))));
}
