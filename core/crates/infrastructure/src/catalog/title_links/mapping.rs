use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::catalog::day::day_number;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub enum MappedKind {
    Show,
    Movie,
    Extra,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
pub struct Airing {
    pub number: u32,
    pub day: i64,
}

#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct TitleMapping {
    pub kind: MappedKind,
    pub mal: Option<u64>,
    pub tmdb: Option<u64>,
    pub tvdb: Option<u64>,
    pub imdb: Option<String>,
    pub airings: Vec<Airing>,
}

fn id_of(value: Option<&Value>) -> Option<u64> {
    let value = value?;
    value
        .as_u64()
        .or_else(|| value.as_str()?.trim().parse().ok())
        .filter(|id| *id > 0)
}

fn kind_of(value: Option<&Value>) -> MappedKind {
    match value.and_then(Value::as_str) {
        Some("TV") => MappedKind::Show,
        Some("MOVIE") => MappedKind::Movie,
        _ => MappedKind::Extra,
    }
}

fn airing_of(number: &str, entry: &Value) -> Option<Airing> {
    let date = entry.get("airDate").or_else(|| entry.get("airdate"))?;
    Some(Airing {
        number: number.parse().ok()?,
        day: day_number(date.as_str()?)?,
    })
}

pub fn parse_mapping(body: &str) -> Option<TitleMapping> {
    let root: Value = serde_json::from_str(body).ok()?;
    let ids = root.get("mappings")?.as_object()?;
    let mut airings: Vec<Airing> = root
        .get("episodes")
        .and_then(Value::as_object)
        .into_iter()
        .flatten()
        .filter_map(|(number, entry)| airing_of(number, entry))
        .collect();
    airings.sort_by_key(|airing| airing.number);
    Some(TitleMapping {
        kind: kind_of(ids.get("type")),
        mal: id_of(ids.get("mal_id")),
        tmdb: id_of(ids.get("themoviedb_id")),
        tvdb: id_of(ids.get("thetvdb_id")),
        imdb: ids
            .get("imdb_id")
            .and_then(Value::as_str)
            .filter(|id| id.starts_with("tt") && id[2..].bytes().all(|b| b.is_ascii_digit()))
            .map(str::to_string),
        airings,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::fixtures;

    #[test]
    fn a_recorded_mapping_gives_ids_and_dated_episodes() {
        let body = fixtures::read("anizip", "titled-mappings.json");
        let mapping = parse_mapping(&body).unwrap();
        assert_eq!(mapping.kind, MappedKind::Show);
        assert_eq!(mapping.mal, Some(59_978));
        assert_eq!(mapping.tmdb, None);
        assert_eq!(mapping.tvdb, Some(424_536));
        assert_eq!(mapping.airings[0].number, 1);
        assert_eq!(mapping.airings[0].day, day_number("2026-01-16").unwrap());
    }

    #[test]
    fn ids_may_be_text_or_numbers_and_specials_are_left_out() {
        let mapping = parse_mapping(
            r#"{"mappings":{"type":"MOVIE","themoviedb_id":"372058","imdb_id":"tt5311514"},
            "episodes":{"S1":{"airDate":"2024-01-01"},"2":{"airdate":"2024-01-08"},
            "1":{"airDate":"2024-01-01"},"3":{}}}"#,
        )
        .unwrap();
        assert_eq!(mapping.kind, MappedKind::Movie);
        assert_eq!(mapping.tmdb, Some(372_058));
        assert_eq!(mapping.imdb.as_deref(), Some("tt5311514"));
        let numbers: Vec<u32> = mapping.airings.iter().map(|airing| airing.number).collect();
        assert_eq!(numbers, vec![1, 2]);
    }

    #[test]
    fn a_broken_or_changed_answer_has_no_mapping() {
        for body in ["", "{", "[]", r#"{"episodes":{}}"#] {
            assert_eq!(parse_mapping(body), None, "{body}");
        }
        let bare = parse_mapping(r#"{"mappings":{"imdb_id":"evil/../x"}}"#).unwrap();
        assert_eq!(bare.kind, MappedKind::Extra);
        assert_eq!(bare.imdb, None);
    }
}
