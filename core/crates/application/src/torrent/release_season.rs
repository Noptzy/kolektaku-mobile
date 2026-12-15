const ROMAN: [(&str, u32); 3] = [("ii", 2), ("iii", 3), ("iv", 4)];
const ORDINALS: [&str; 4] = ["st", "nd", "rd", "th"];

fn number(word: &str) -> Option<u32> {
    (!word.is_empty() && word.len() <= 2 && word.chars().all(|letter| letter.is_ascii_digit()))
        .then(|| word.parse().ok())
        .flatten()
}

fn tagged(word: &str) -> Option<u32> {
    let rest = word.strip_prefix('s')?;
    let digits: String = rest.chars().take_while(char::is_ascii_digit).collect();
    let after = &rest[digits.len()..];
    let episode_tag = after.strip_prefix('e').is_some_and(|tail| {
        !tail.is_empty()
            && tail
                .chars()
                .all(|letter| letter.is_ascii_digit() || letter == 'v')
    });
    (after.is_empty() || episode_tag)
        .then(|| number(&digits))
        .flatten()
}

fn ordinal(word: &str) -> Option<u32> {
    ORDINALS
        .iter()
        .find_map(|suffix| word.strip_suffix(suffix))
        .and_then(number)
}

fn name_part(title: &str) -> String {
    let lower = title.to_lowercase();
    let without_group = match lower.strip_prefix('[') {
        Some(rest) => rest.split_once(']').map_or(rest, |(_, after)| after),
        None => &lower,
    };
    without_group
        .split(['[', '('])
        .next()
        .unwrap_or_default()
        .to_string()
}

pub fn season_in(title: &str) -> Option<u32> {
    let name = name_part(title);
    let words: Vec<&str> = name
        .split(|letter: char| !letter.is_ascii_alphanumeric())
        .filter(|word| !word.is_empty())
        .collect();
    words.iter().enumerate().find_map(|(at, word)| {
        let next = words.get(at + 1).copied().unwrap_or_default();
        tagged(word)
            .or_else(|| (*word == "season").then(|| number(next)).flatten())
            .or_else(|| (next == "season").then(|| ordinal(word)).flatten())
            .or_else(|| {
                ROMAN
                    .iter()
                    .find(|(roman, _)| roman == word)
                    .map(|(_, value)| *value)
            })
    })
}

pub fn wanted_season(titles: &[String]) -> u32 {
    titles
        .iter()
        .find_map(|title| season_in(title))
        .unwrap_or(1)
}

pub fn same_season(release_title: &str, wanted: u32) -> bool {
    season_in(release_title).is_none_or(|season| season == wanted)
}

#[cfg(test)]
mod tests {
    use super::{same_season, season_in, wanted_season};

    #[test]
    fn the_season_is_read_from_common_release_names() {
        let names = [
            (
                "[SubsPlease] Sousou no Frieren S2 - 01 (1080p) [4277EF46].mkv",
                Some(2),
            ),
            (
                "[Erai-raws] Sousou no Frieren 2nd Season - 01 [1080p CR WEB-DL AVC AAC]",
                Some(2),
            ),
            (
                "Frieren Beyond Journey's End - S01E01 (BD Remux 1080p AVC FLAC AAC)",
                Some(1),
            ),
            ("Re.Zero.Season 3.E05.1080p", Some(3)),
            ("[G] Mushoku Tensei II - 03 (1080p)", Some(2)),
            (
                "[SubsPlease] Sousou no Frieren - 01 (1080p) [F02B9CEE].mkv",
                None,
            ),
            ("[S2 Group] Show - 01 (1080p)", None),
            ("[G] Show - 01 [Season 2 batch]", None),
        ];
        for (name, season) in names {
            assert_eq!(season_in(name), season, "{name}");
        }
    }

    #[test]
    fn only_releases_of_another_season_are_dropped() {
        let first = wanted_season(&["Sousou no Frieren".into(), "Frieren".into()]);
        assert_eq!(first, 1);
        assert!(same_season(
            "[SubsPlease] Sousou no Frieren - 01 (1080p)",
            first
        ));
        assert!(same_season("Frieren - S01E01 (BD Remux 1080p)", first));
        assert!(!same_season(
            "[SubsPlease] Sousou no Frieren S2 - 01 (1080p)",
            first
        ));
        let second = wanted_season(&["Sousou no Frieren 2nd Season".into()]);
        assert_eq!(second, 2);
        assert!(same_season(
            "[Erai-raws] Sousou no Frieren 2nd Season - 01",
            second
        ));
        assert!(!same_season("Frieren - S01E01 (BD Remux 1080p)", second));
    }
}
