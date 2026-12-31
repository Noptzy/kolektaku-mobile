use serde::{Deserialize, Serialize};

use crate::media::{MediaKind, MediaRef};

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct FavoriteInput {
    pub media: MediaRef,
    pub kind: MediaKind,
    pub title: String,
    pub cover_url: Option<String>,
    #[serde(default)]
    pub score: Option<f32>,
    #[serde(default)]
    pub year: Option<u16>,
    #[serde(default)]
    pub format: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Favorite {
    #[serde(flatten)]
    pub entry: FavoriteInput,
    pub added_at_secs: u64,
}

impl Favorite {
    pub fn added(entry: FavoriteInput, added_at_secs: u64) -> Self {
        Self {
            entry,
            added_at_secs,
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::media::MediaId;

    fn input() -> FavoriteInput {
        FavoriteInput {
            media: MediaRef::catalog(MediaId::new(21519).unwrap()),
            kind: MediaKind::Anime,
            title: "Kimi no Na wa.".into(),
            cover_url: None,
            score: None,
            year: None,
            format: None,
        }
    }

    #[test]
    fn added_records_the_timestamp() {
        assert_eq!(Favorite::added(input(), 42).added_at_secs, 42);
    }

    #[test]
    fn json_is_flat_and_round_trips() {
        let favorite = Favorite::added(input(), 42);
        let json = serde_json::to_string(&favorite).unwrap();
        assert!(json.contains("\"title\":\"Kimi no Na wa.\""));
        assert_eq!(serde_json::from_str::<Favorite>(&json).unwrap(), favorite);
    }

    #[test]
    fn a_favorite_saved_before_the_facts_existed_still_reads() {
        let favorite = Favorite::added(input(), 42);
        let mut old = serde_json::to_value(&favorite).unwrap();
        for fact in ["score", "year", "format"] {
            old.as_object_mut().unwrap().remove(fact);
        }
        assert_eq!(serde_json::from_value::<Favorite>(old).unwrap(), favorite);
    }

    #[test]
    fn the_facts_of_the_title_are_kept() {
        let entry = FavoriteInput {
            score: Some(8.5),
            year: Some(2016),
            format: Some("MOVIE".into()),
            ..input()
        };
        let json = serde_json::to_string(&Favorite::added(entry.clone(), 42)).unwrap();
        assert_eq!(
            serde_json::from_str::<Favorite>(&json).unwrap().entry,
            entry
        );
    }
}
