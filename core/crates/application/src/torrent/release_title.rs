use domain::torrent::{EpisodeSpan, ReleaseOrigin, ReleaseTitle};

use super::release_words::{
    codec_in, codec_of, is_ten_bit, language_of, leading_number, origin_of, resolution_of, words,
};

const BATCH_WORDS: [&str; 3] = ["batch", "complete", "complete-series"];
const RANGE_MARKS: [char; 2] = ['-', '~'];

fn bracket_group(title: &str) -> Option<(String, &str)> {
    let rest = title.strip_prefix('[')?;
    let (group, after) = rest.split_once(']')?;
    Some((group.trim().to_string(), after))
}

fn scene_group(title: &str) -> Option<String> {
    let stem = title
        .trim()
        .trim_end_matches(".mkv")
        .trim_end_matches(".mp4");
    let (_, group) = stem.rsplit_once('-')?;
    let plain = !group.is_empty() && group.chars().all(|letter| letter.is_ascii_alphanumeric());
    let tagged = stem.contains('.') && !stem.contains(" - ");
    (plain && tagged && resolution_of(&group.to_lowercase()).is_none()).then(|| group.to_string())
}

fn span_after(text: &str) -> Option<EpisodeSpan> {
    let (first, rest) = leading_number(text.trim_start())?;
    if let Some((episode, _)) = rest.strip_prefix('x').and_then(leading_number) {
        return Some(EpisodeSpan::Single(episode));
    }
    let rest = rest.trim_start_matches(|letter: char| letter == 'v' || letter.is_ascii_digit());
    let after_mark = rest.trim_start().strip_prefix(RANGE_MARKS);
    if let Some((last, _)) = after_mark.and_then(|tail| leading_number(tail.trim_start()))
        && last > first
    {
        return Some(EpisodeSpan::Range { first, last });
    }
    Some(EpisodeSpan::Single(first))
}

fn dash_episode(body: &str) -> Option<EpisodeSpan> {
    body.match_indices(" - ")
        .filter_map(|(at, _)| span_after(&body[at + 3..]))
        .last()
}

fn tagged_episode(words: &[String]) -> Option<EpisodeSpan> {
    words.iter().find_map(|word| {
        let after_season = word
            .strip_prefix('s')
            .and_then(leading_number)
            .and_then(|(_, rest)| rest.strip_prefix('e'));
        let tagged = after_season
            .or_else(|| word.strip_prefix("ep"))
            .or_else(|| word.strip_prefix('e'));
        let (number, rest) = leading_number(tagged?)?;
        (rest.is_empty() || rest.starts_with('v')).then_some(EpisodeSpan::Single(number))
    })
}

fn bracket_range(body: &str) -> Option<EpisodeSpan> {
    body.split(['[', '('])
        .skip(1)
        .filter_map(|part| part.split([']', ')']).next())
        .find_map(|inside| match span_after(inside)? {
            span @ EpisodeSpan::Range { .. } => Some(span),
            EpisodeSpan::Single(_) | EpisodeSpan::Whole => None,
        })
}

fn episodes(body: &str, words: &[String]) -> Option<EpisodeSpan> {
    let dashed = dash_episode(body);
    let range = bracket_range(body).or(dashed.filter(EpisodeSpan::is_batch));
    if range.is_some() {
        return range;
    }
    if words
        .iter()
        .any(|word| BATCH_WORDS.contains(&word.as_str()))
    {
        return Some(EpisodeSpan::Whole);
    }
    dashed.or_else(|| tagged_episode(words))
}

pub fn parse_release_title(title: &str) -> ReleaseTitle {
    let (group, body) = match bracket_group(title) {
        Some((group, body)) => (Some(group), body),
        None => (scene_group(title), title),
    };
    let words = words(body);
    let lower = body.to_lowercase();
    let mut parsed = ReleaseTitle {
        group,
        episodes: episodes(body, &words),
        codec: codec_in(body),
        dual_audio: lower.contains("dual audio")
            || lower.contains("dual-audio")
            || lower.contains("dual.audio")
            || words.iter().any(|word| word == "dual"),
        multi_subs: lower.contains("multi-sub")
            || lower.contains("multisub")
            || lower.contains("multiple subtitle")
            || lower.contains("multi sub"),
        remux: words.iter().any(|word| word.contains("remux")),
        ..ReleaseTitle::default()
    };
    for word in &words {
        let parts = || std::iter::once(word.as_str()).chain(word.split('-'));
        parsed.resolution = parsed
            .resolution
            .or_else(|| parts().find_map(resolution_of));
        parsed.codec = parsed.codec.or_else(|| parts().find_map(codec_of));
        parsed.origin = parsed.origin.or_else(|| origin_of(word));
        parsed.ten_bit |= parts().any(is_ten_bit);
        if let Some(code) = language_of(word)
            && !parsed.subtitle_languages.iter().any(|known| known == code)
        {
            parsed.subtitle_languages.push(code.to_string());
        }
    }
    if parsed.remux && parsed.origin.is_none() {
        parsed.origin = Some(ReleaseOrigin::Bluray);
    }
    parsed
}

#[cfg(test)]
mod tests;
