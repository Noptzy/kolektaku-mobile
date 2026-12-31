use std::sync::Arc;

use domain::film::{FilmDetail, FilmSpot};
use domain::stream::SubtitleTrack;

use super::retime::{retimed, same_timeline};
use crate::ports::SubtitleLibrary;
use crate::streaming::Cue;

const LEAST_LINES: usize = 50;
const MOST_SPOKEN: usize = 2;
const SAME_MS: u64 = 60;

pub fn title_id_in(detail: &FilmDetail) -> Option<String> {
    detail
        .links
        .iter()
        .flat_map(|link| link.url.split('/'))
        .find(|part| {
            part.strip_prefix("tt").is_some_and(|rest| {
                !rest.is_empty() && rest.bytes().all(|one| one.is_ascii_digit())
            })
        })
        .map(ToString::to_string)
}

pub struct SubtitleVersions {
    library: Arc<dyn SubtitleLibrary>,
}

impl SubtitleVersions {
    pub fn new(library: Arc<dyn SubtitleLibrary>) -> Self {
        Self { library }
    }

    pub async fn one_per_language(
        &self,
        title_id: &str,
        spot: Option<FilmSpot>,
    ) -> Vec<SubtitleTrack> {
        let mut kept: Vec<SubtitleTrack> = Vec::new();
        for track in self.library.versions(title_id, spot).await {
            if kept.iter().all(|one| one.language != track.language) {
                kept.push(track);
            }
        }
        kept
    }

    pub async fn in_language(
        &self,
        title_id: &str,
        spot: Option<FilmSpot>,
        language: &str,
        most: usize,
    ) -> Vec<SubtitleTrack> {
        let mut found = self.library.versions(title_id, spot).await;
        found.retain(|track| track.language.as_deref() == Some(language));
        if found.len() <= most {
            return found;
        }
        let late = found.split_off(found.len() - most / 3);
        found.truncate(most - late.len());
        found.extend(late);
        found
    }
}

fn is_same(one: &[Cue], other: &[Cue]) -> bool {
    one.len() == other.len()
        && one
            .iter()
            .zip(other)
            .all(|(a, b)| a.start_ms.abs_diff(b.start_ms) <= SAME_MS)
}

pub fn distinct(versions: Vec<Vec<Cue>>) -> Vec<Vec<Cue>> {
    let mut kept: Vec<Vec<Cue>> = Vec::new();
    for lines in versions {
        let known = kept.iter().any(|one| is_same(one, &lines));
        if lines.len() >= LEAST_LINES && !known {
            kept.push(lines);
        }
    }
    kept
}

pub fn on_every_timeline(own: Vec<Vec<Cue>>, guides: Vec<Vec<Cue>>, most: usize) -> Vec<Vec<Cue>> {
    let mut timelines: Vec<Vec<Cue>> = Vec::new();
    for guide in guides {
        let known = timelines.iter().any(|one| same_timeline(one, &guide));
        if guide.len() >= LEAST_LINES && !known {
            timelines.push(guide);
        }
    }
    let mut kept = own;
    let told = kept.clone();
    for guide in timelines {
        if kept.len() >= most {
            break;
        }
        if kept.iter().any(|one| same_timeline(one, &guide)) {
            continue;
        }
        if let Some(lines) = told
            .iter()
            .take(MOST_SPOKEN)
            .find_map(|one| retimed(one, &guide))
        {
            kept.push(lines);
        }
    }
    kept
}

#[cfg(test)]
#[path = "subtitle_versions_tests.rs"]
mod tests;
