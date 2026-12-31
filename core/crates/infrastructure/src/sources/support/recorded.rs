const RECORDED: [&str; 14] = [
    "cam",
    "hdcam",
    "camrip",
    "hdcamrip",
    "ts",
    "hdts",
    "tsrip",
    "telesync",
    "tc",
    "hdtc",
    "telecine",
    "hc",
    "workprint",
    "indoxxi",
];
const RECORDED_PAIRS: [&str; 2] = ["hd ts", "hd tc"];

pub fn from_a_cinema(name: &str) -> bool {
    let words: Vec<String> = name
        .to_lowercase()
        .split(|sign: char| !sign.is_alphanumeric())
        .filter(|word| !word.is_empty())
        .map(ToString::to_string)
        .collect();
    let paired = words
        .windows(2)
        .any(|pair| RECORDED_PAIRS.contains(&pair.join(" ").as_str()));
    paired || words.iter().any(|word| RECORDED.contains(&word.as_str()))
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn cinema_recordings_are_known_by_their_name() {
        for name in [
            "Joker.2019.720p.HDCAM-GETB8",
            "Film.2023.HD-TS-C1NEM4",
            "Cam",
        ] {
            assert!(from_a_cinema(name), "{name}");
        }
        for name in ["Camp.Rock.2008.WEBRip.x264", "Film.2023.BluRay-DTS"] {
            assert!(!from_a_cinema(name), "{name}");
        }
    }
}
