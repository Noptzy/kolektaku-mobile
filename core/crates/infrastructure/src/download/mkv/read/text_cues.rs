use application::streaming::Cue;

use super::blocks::TextBlock;
use super::tracks::TrackInfo;

const FALLBACK_DURATION_MS: u64 = 3_000;
const MAX_CUES: usize = 20_000;
const ASS_FIELDS: usize = 9;
const NOT_DIALOGUE: [&str; 6] = ["\\pos", "\\move", "\\clip", "\\p1", "\\k", "\\K"];

fn without(text: &str, open: char, close: char) -> String {
    let mut kept = String::with_capacity(text.len());
    let mut inside = false;
    for character in text.chars() {
        match character {
            _ if character == open => inside = true,
            _ if character == close && inside => inside = false,
            _ if !inside => kept.push(character),
            _ => {}
        }
    }
    kept
}

fn tidy(text: &str) -> String {
    text.lines()
        .map(str::trim)
        .filter(|line| !line.is_empty())
        .collect::<Vec<_>>()
        .join("\n")
}

pub fn ass_dialogue(data: &str) -> Option<String> {
    let fields: Vec<&str> = data.splitn(ASS_FIELDS, ',').collect();
    let [.., effect, text] = fields.as_slice() else {
        return None;
    };
    if fields.len() < ASS_FIELDS || !effect.trim().is_empty() {
        return None;
    }
    if NOT_DIALOGUE.iter().any(|tag| text.contains(tag)) {
        return None;
    }
    let plain = without(text, '{', '}')
        .replace("\\N", "\n")
        .replace("\\n", "\n")
        .replace("\\h", " ");
    Some(tidy(&plain)).filter(|line| !line.is_empty())
}

pub fn plain_text(data: &str) -> Option<String> {
    Some(tidy(&without(data, '<', '>'))).filter(|line| !line.is_empty())
}

pub fn cues_for(track: &TrackInfo, blocks: &[TextBlock]) -> Vec<Cue> {
    let ass = track.codec != "S_TEXT/UTF8";
    let mut cues: Vec<Cue> = blocks
        .iter()
        .filter(|block| block.track == track.number)
        .filter_map(|block| {
            let data = String::from_utf8_lossy(&block.data);
            let text = if ass {
                ass_dialogue(&data)
            } else {
                plain_text(&data)
            }?;
            let duration = block.duration_ms.unwrap_or(FALLBACK_DURATION_MS);
            Some(Cue {
                start_ms: block.start_ms,
                end_ms: block.start_ms + duration,
                text,
            })
        })
        .take(MAX_CUES)
        .collect();
    cues.sort_by_key(|cue| cue.start_ms);
    cues.dedup_by(|later, earlier| {
        later.start_ms == earlier.start_ms && later.text == earlier.text
    });
    cues
}
