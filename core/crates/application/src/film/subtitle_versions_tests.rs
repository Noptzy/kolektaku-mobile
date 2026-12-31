use domain::film::{FilmCard, FilmRef};
use domain::media::{ExternalLink, LinkKind};
use domain::stream::SubtitleVariant;

use super::*;
use crate::ports::BoxFuture;

struct Shelf(Vec<(&'static str, &'static str)>);

impl SubtitleLibrary for Shelf {
    fn versions<'a>(
        &'a self,
        _title_id: &'a str,
        _spot: Option<FilmSpot>,
    ) -> BoxFuture<'a, Vec<SubtitleTrack>> {
        let tracks = self.0.iter().map(|(language, url)| SubtitleTrack {
            label: "Label".into(),
            language: Some((*language).into()),
            variant: SubtitleVariant::Full,
            url: (*url).into(),
            is_default: false,
        });
        let tracks = tracks.collect();
        Box::pin(async move { tracks })
    }
}

fn urls(tracks: &[SubtitleTrack]) -> Vec<&str> {
    tracks.iter().map(|track| track.url.as_str()).collect()
}

fn lines(count: u64, first_ms: u64) -> Vec<Cue> {
    (0..count)
        .map(|at| Cue {
            start_ms: first_ms + at * 3_000,
            end_ms: first_ms + at * 3_000 + 1_000,
            text: "Halo".into(),
        })
        .collect()
}

#[test]
fn the_title_id_is_found_in_the_links() {
    let mut detail = FilmDetail::new(FilmCard::new(FilmRef::movie(1), "Dune"));
    assert_eq!(title_id_in(&detail), None);
    for url in [
        "https://dune.test/ttx",
        "https://index.test/title/tt15239678/",
    ] {
        detail.links.push(ExternalLink {
            site: "Situs".into(),
            url: url.into(),
            kind: LinkKind::Info,
        });
    }
    assert_eq!(title_id_in(&detail).as_deref(), Some("tt15239678"));
}

#[tokio::test]
async fn each_language_is_offered_once() {
    let shelf = Shelf(vec![("id", "a"), ("en", "b"), ("id", "c")]);
    let versions = SubtitleVersions::new(Arc::new(shelf));
    assert_eq!(
        urls(&versions.one_per_language("tt1", None).await),
        ["a", "b"]
    );
}

#[tokio::test]
async fn a_long_list_keeps_both_ends() {
    let shelf = Shelf(vec![
        ("id", "1"),
        ("en", "x"),
        ("id", "2"),
        ("id", "3"),
        ("id", "4"),
        ("id", "5"),
    ]);
    let versions = SubtitleVersions::new(Arc::new(shelf));
    let all = versions.in_language("tt1", None, "id", 9).await;
    assert_eq!(urls(&all), ["1", "2", "3", "4", "5"]);
    let some = versions.in_language("tt1", None, "id", 3).await;
    assert_eq!(urls(&some), ["1", "2", "5"]);
}

#[test]
fn copies_and_scraps_are_left_out() {
    let kept = distinct(vec![
        lines(60, 0),
        lines(60, 30),
        lines(60, 900),
        lines(4, 0),
    ]);
    assert_eq!(kept, [lines(60, 0), lines(60, 900)]);
}

fn spoken(late: u64) -> Vec<Cue> {
    let mut at = 5_000 + late;
    (0..300_u64)
        .map(|one| {
            at += 1_500 + (one * one * 733 + one * 157) % 4_200;
            Cue {
                start_ms: at,
                end_ms: at + 700 + (one * 397) % 1_300,
                text: format!("baris {one}"),
            }
        })
        .collect()
}

#[test]
fn the_lines_are_moved_to_every_other_timeline_once() {
    let guides = vec![spoken(90), spoken(12_000), spoken(12_090), lines(4, 0)];
    let all = on_every_timeline(vec![spoken(0)], guides, 9);
    assert_eq!(all.len(), 2);
    assert_eq!(all[0], spoken(0));
    let gap = all[1][150].start_ms - spoken(0)[150].start_ms;
    assert!(gap.abs_diff(12_000) < 60, "{gap}");
}

#[test]
fn no_lines_stay_no_lines_and_the_most_is_kept() {
    assert!(on_every_timeline(Vec::new(), vec![spoken(0)], 9).is_empty());
    let guides = vec![spoken(12_000), spoken(24_000)];
    assert_eq!(on_every_timeline(vec![spoken(0)], guides, 2).len(), 2);
}
