use domain::media::VoiceActor;

use crate::catalog::anilist::schema::{RawVoiceActor, RawVoiceRole};

const DEFAULT_LANGUAGE: &str = "Japanese";
const YOUNGER_SELF: [&str; 4] = ["child", "young", "kid", "baby"];

#[derive(PartialEq, Eq, PartialOrd, Ord)]
enum Standing {
    Main,
    Current,
    Partly,
    Younger,
}

fn standing(notes: Option<&str>) -> Standing {
    let notes = notes.unwrap_or_default().trim().to_lowercase();
    if notes.is_empty() {
        Standing::Main
    } else if YOUNGER_SELF.iter().any(|word| notes.contains(word)) {
        Standing::Younger
    } else if notes.ends_with('-') {
        Standing::Current
    } else {
        Standing::Partly
    }
}

fn map_voice_actor(actor: RawVoiceActor) -> VoiceActor {
    VoiceActor {
        id: actor.id,
        name: actor.name.full.unwrap_or_default(),
        image_url: actor.image.and_then(|image| image.large),
        language: actor.language_v2.unwrap_or_else(|| DEFAULT_LANGUAGE.into()),
    }
}

pub fn map_voices(roles: Option<Vec<RawVoiceRole>>) -> Vec<VoiceActor> {
    let mut roles = roles.unwrap_or_default();
    roles.sort_by_key(|role| standing(role.role_notes.as_deref()));
    roles
        .into_iter()
        .filter_map(|role| role.voice_actor)
        .map(map_voice_actor)
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn names(roles: &[(&str, Option<&str>)]) -> Vec<String> {
        let raw: Vec<_> = roles
            .iter()
            .enumerate()
            .map(|(id, (name, notes))| {
                serde_json::json!({
                    "roleNotes": notes,
                    "voiceActor": { "id": id, "name": { "full": name } }
                })
            })
            .collect();
        let raw = serde_json::from_value(serde_json::Value::Array(raw)).unwrap();
        map_voices(Some(raw))
            .into_iter()
            .map(|actor| actor.name)
            .collect()
    }

    #[test]
    fn the_main_voice_comes_before_the_younger_self() {
        let found = names(&[
            ("Arisa Kiyoto", Some("Childhood")),
            ("Chiaki Kobayashi", None),
        ]);
        assert_eq!(found, ["Chiaki Kobayashi", "Arisa Kiyoto"]);
    }

    #[test]
    fn whoever_still_voices_the_part_comes_before_the_former_one() {
        let found = names(&[
            ("Kazuki Yao", Some("eps 233-1122")),
            ("Junko Noda", Some("Young")),
            ("Subaru Kimura", Some("eps 1123-")),
        ]);
        assert_eq!(found, ["Subaru Kimura", "Kazuki Yao", "Junko Noda"]);
    }

    #[test]
    fn equal_voices_keep_their_order_and_an_empty_role_is_left_out() {
        assert_eq!(names(&[("A", None), ("B", None)]), ["A", "B"]);
        let empty = serde_json::from_str(r#"[{"roleNotes":null,"voiceActor":null}]"#).unwrap();
        assert!(map_voices(Some(empty)).is_empty());
        assert!(map_voices(None).is_empty());
    }
}
