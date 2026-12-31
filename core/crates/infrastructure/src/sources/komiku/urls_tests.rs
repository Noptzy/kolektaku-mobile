use domain::error::SourceError;

use super::urls::{KomikuUrls, Shelf};

fn urls() -> KomikuUrls {
    KomikuUrls::new("https://komiku.example").unwrap()
}

#[test]
fn listings_carry_their_order_page_and_genre() {
    let api = "https://komiku.example/api/comics";
    assert_eq!(
        urls().listing(&Shelf::Newest, 2).unwrap(),
        format!("{api}?sort=latest&per_page=24&page=2")
    );
    assert_eq!(
        urls().listing(&Shelf::Genre("Action", true), 1).unwrap(),
        format!("{api}?sort=title&per_page=24&page=1&genre=action")
    );
}

#[test]
fn searches_are_escaped() {
    assert_eq!(
        urls().search(" spy & family ", 1),
        "https://komiku.example/api/search?q=spy+%26+family&page=1"
    );
}

#[test]
fn old_and_new_ids_lead_to_the_same_addresses() {
    let api = "https://komiku.example/api/comics/chainsaw-man";
    for id in ["chainsaw-man", "123213-chainsaw-man"] {
        assert_eq!(urls().detail(id).unwrap(), api);
        assert_eq!(urls().chapters(id).unwrap(), format!("{api}/chapters"));
    }
    for (id, number) in [
        ("chainsaw-man-chapter-01", "1"),
        ("chainsaw-man-chapter-10-5", "10.5"),
        ("chainsaw-man-chapter-232", "232"),
    ] {
        assert_eq!(
            urls().pages(id).unwrap(),
            format!("{api}/chapters/{number}/pages?merged=1")
        );
    }
}

#[test]
fn ids_that_could_leave_the_site_are_refused() {
    for bad in ["../x", "a/b", "", "a?b"] {
        assert!(matches!(urls().detail(bad), Err(SourceError::NotFound(_))));
        assert!(matches!(urls().chapters(bad), Err(SourceError::NotFound(_))));
        assert!(matches!(urls().pages(bad), Err(SourceError::NotFound(_))));
        let genre = urls().listing(&Shelf::Genre(bad, false), 1);
        assert!(matches!(genre, Err(SourceError::NotFound(_))));
    }
}
