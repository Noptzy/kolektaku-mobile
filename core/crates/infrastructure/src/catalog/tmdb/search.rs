use serde::Deserialize;

use super::model::TmdbRef;
use crate::catalog::title_links::TitleHint;

#[derive(Debug, Deserialize)]
pub struct RawSearch {
    pub results: Vec<RawCandidate>,
}

#[derive(Debug, Deserialize)]
pub struct RawCandidate {
    pub id: u64,
    #[serde(alias = "title")]
    pub name: Option<String>,
    #[serde(alias = "original_title")]
    pub original_name: Option<String>,
    #[serde(alias = "release_date")]
    pub first_air_date: Option<String>,
}

pub fn only_match(raw: RawSearch, hint: &TitleHint) -> Option<TmdbRef> {
    let mut fitting = raw.results.into_iter().filter(|candidate| {
        let names = [
            candidate.name.as_deref(),
            candidate.original_name.as_deref(),
        ];
        hint.fits(names, candidate.first_air_date.as_deref())
    });
    let found = fitting.next()?.id;
    if fitting.next().is_some() {
        return None;
    }
    Some(if hint.movie {
        TmdbRef::Movie(found)
    } else {
        TmdbRef::Show(found)
    })
}

#[cfg(test)]
mod tests {
    use domain::media::{
        MediaDate, MediaDetail, MediaFormat, MediaId, MediaKind, MediaSummary, MediaTitle,
    };

    use super::*;

    fn hint(format: MediaFormat) -> TitleHint {
        let mut summary = MediaSummary::new(
            MediaId::new(1).unwrap(),
            MediaKind::Anime,
            MediaTitle::new("Spirit Circle"),
        );
        summary.format = Some(format);
        let mut detail = MediaDetail::new(summary);
        detail.start_date = MediaDate {
            year: Some(2026),
            month: Some(10),
            day: Some(3),
        };
        TitleHint::of(&detail).unwrap()
    }

    fn pick(json: &str, format: MediaFormat) -> Option<TmdbRef> {
        only_match(serde_json::from_str(json).unwrap(), &hint(format))
    }

    #[test]
    fn the_single_exact_candidate_is_linked() {
        let shows = r#"{"results":[
            {"id":5,"name":"Spirit Circle","first_air_date":"1999-01-01"},
            {"id":7,"name":"Spirit Circle","original_name":"x","first_air_date":"2026-10-04"}]}"#;
        assert_eq!(pick(shows, MediaFormat::Tv), Some(TmdbRef::Show(7)));
        let movies = r#"{"results":[{"id":9,"title":"x","original_title":"Spirit Circle",
            "release_date":"2026-10-03"}]}"#;
        assert_eq!(pick(movies, MediaFormat::Movie), Some(TmdbRef::Movie(9)));
    }

    #[test]
    fn doubtful_or_missing_candidates_are_never_guessed() {
        let twins = r#"{"results":[
            {"id":1,"name":"Spirit Circle","first_air_date":"2026-10-03"},
            {"id":2,"name":"Spirit Circle","first_air_date":"2026-10-04"}]}"#;
        assert_eq!(pick(twins, MediaFormat::Tv), None);
        assert_eq!(pick(r#"{"results":[]}"#, MediaFormat::Tv), None);
    }
}
