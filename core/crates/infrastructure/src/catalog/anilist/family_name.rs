const SHORTEST_HEAD: usize = 6;
const ENDINGS: [&str; 17] = [
    "season", "part", "cour", "final", "the", "movie", "tv", "ova", "ona", "ii", "iii", "iv", "v",
    "vi", "first", "second", "third",
];

fn is_ordinal(word: &str) -> bool {
    ["st", "nd", "rd", "th"].iter().any(|end| {
        word.strip_suffix(end)
            .is_some_and(|number| number.parse::<u8>().is_ok())
    })
}

fn is_ending(word: &str) -> bool {
    let plain: String = word
        .chars()
        .filter(|letter| letter.is_alphanumeric())
        .collect::<String>()
        .to_lowercase();
    plain.is_empty()
        || ENDINGS.contains(&plain.as_str())
        || is_ordinal(&plain)
        || (plain.len() <= 2 && plain.parse::<u8>().is_ok())
}

pub fn family_name(title: &str) -> String {
    let head = title
        .match_indices(':')
        .map(|(at, _)| title[..at].trim())
        .find(|head| head.chars().count() >= SHORTEST_HEAD)
        .unwrap_or(title);
    let mut words: Vec<&str> = head.split_whitespace().collect();
    while words.len() > 1 && words.last().is_some_and(|word| is_ending(word)) {
        words.pop();
    }
    words.join(" ")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn season_marks_and_subtitles_are_left_out() {
        let cases = [
            ("Boku no Hero Academia 7", "Boku no Hero Academia"),
            (
                "Boku no Hero Academia FINAL SEASON",
                "Boku no Hero Academia",
            ),
            (
                "Shingeki no Kyojin: The Final Season - Kanketsu-hen",
                "Shingeki no Kyojin",
            ),
            ("Tokyo Ghoul:re 2nd Season", "Tokyo Ghoul"),
            (
                "Kimetsu no Yaiba Movie: Mugen Ressha-hen",
                "Kimetsu no Yaiba",
            ),
            ("Mushoku Tensei II Part 2", "Mushoku Tensei"),
            ("Steins;Gate 0", "Steins;Gate"),
        ];
        for (title, name) in cases {
            assert_eq!(family_name(title), name);
        }
    }

    #[test]
    fn a_name_that_only_looks_like_a_mark_is_kept() {
        for title in ["86", "Mob Psycho 100", "Final", "Re:ZERO", "K"] {
            assert_eq!(family_name(title), title);
        }
        assert_eq!(family_name("  "), "");
    }
}
