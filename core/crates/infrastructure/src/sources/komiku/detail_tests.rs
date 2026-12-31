use domain::error::SourceError;

use super::detail::{parse_chapters, parse_detail, parse_pages};
use crate::fixtures;

#[test]
fn reads_the_title_its_other_names_synopsis_and_chapter_count() {
    let units = parse_chapters(&fixtures::komiku("chapters.json"), "chainsaw-man").unwrap();
    let body = fixtures::komiku("detail.json");
    let detail = parse_detail(&body, "123213-chainsaw-man", &units).unwrap();
    assert_eq!(detail.item.item_id.as_str(), "123213-chainsaw-man");
    assert_eq!(detail.item.title, "Chainsaw Man");
    assert_eq!(detail.type_text.as_deref(), Some("Manga"));
    assert_eq!(detail.alternative_titles, vec!["Manusia Gergaji Mesin"]);
    assert!(detail.genres.iter().any(|genre| genre == "Action"));
    assert!(detail.synopsis.contains("Denji"));
    assert!(detail.item.cover_url.unwrap().ends_with("/cover.webp"));
    assert_eq!(detail.unit_count, Some(232));
    assert_eq!(detail.item.latest_label.as_deref(), Some("Chapter 232"));
}

#[test]
fn a_title_without_chapters_still_shows_what_the_site_says() {
    let detail = parse_detail(&fixtures::komiku("detail.json"), "chainsaw-man", &[]).unwrap();
    assert_eq!(detail.unit_count, None);
    assert_eq!(detail.item.latest_label.as_deref(), Some("Chapter 232"));
}

#[test]
fn chapters_run_lowest_first_once_each_and_without_paid_ones() {
    let body = r#"{"chapters":[{"number":11},{"number":10.5},{"number":10},
        {"number":10},{"number":12,"is_premium":true}]}"#;
    let chapters: Vec<(String, f64, String)> = parse_chapters(body, "x")
        .unwrap()
        .into_iter()
        .map(|unit| (unit.id, unit.number, unit.label))
        .collect();
    assert_eq!(
        chapters,
        vec![
            ("x-chapter-10".into(), 10.0, "Chapter 10".into()),
            ("x-chapter-10.5".into(), 10.5, "Chapter 10.5".into()),
            ("x-chapter-11".into(), 11.0, "Chapter 11".into()),
        ]
    );
}

#[test]
fn pages_follow_their_numbers_and_parts() {
    let pages = parse_pages(&fixtures::komiku("pages.json")).unwrap().pages;
    assert_eq!(pages.len(), 30);
    assert!(pages[0].url.ends_with("/1.webp") && pages[29].url.ends_with("/30.webp"));
    let body = r#"{"pages":[{"page_number":2,"part":1,"src":"https://a/2"},
        {"page_number":1,"part":2,"src":"https://a/1b"},{"page_number":1,"part":1,"src":"https://a/1a"},
        {"page_number":3,"part":1,"src":"javascript:x"}]}"#;
    let urls: Vec<String> = parse_pages(body)
        .unwrap()
        .pages
        .into_iter()
        .map(|page| page.url)
        .collect();
    assert_eq!(urls, vec!["https://a/1a", "https://a/1b", "https://a/2"]);
}

#[test]
fn unreadable_or_empty_answers_are_a_markup_change() {
    let changed = |error| matches!(error, SourceError::MarkupChanged(_));
    assert!(changed(parse_pages(r#"{"pages":[]}"#).unwrap_err()));
    assert!(changed(parse_pages("<main></main>").unwrap_err()));
    assert!(changed(parse_chapters("{}", "x").unwrap_err()));
    assert!(changed(parse_detail("{}", "x", &[]).unwrap_err()));
}
