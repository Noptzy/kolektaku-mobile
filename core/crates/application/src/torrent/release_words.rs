use domain::torrent::{ReleaseOrigin, VideoCodec};

const SEPARATORS: [char; 9] = [' ', '.', '_', '[', ']', '(', ')', ',', '+'];
const WEB_MARKS: [&str; 12] = [
    "web", "web-dl", "webrip", "web-rip", "cr", "amzn", "nf", "dsnp", "adn", "hidive", "b-global",
    "bilibili",
];
const BLURAY_MARKS: [&str; 7] = [
    "bd", "bdrip", "bd-rip", "bluray", "blu-ray", "bdmv", "bdremux",
];
const LANGUAGES: [(&str, &str); 10] = [
    ("eng", "en"),
    ("english", "en"),
    ("ind", "id"),
    ("indonesian", "id"),
    ("indo", "id"),
    ("spa", "es"),
    ("por", "pt"),
    ("ara", "ar"),
    ("ger", "de"),
    ("fre", "fr"),
];

pub fn words(text: &str) -> Vec<String> {
    text.split(|letter| SEPARATORS.contains(&letter))
        .filter(|word| !word.is_empty())
        .map(str::to_lowercase)
        .collect()
}

pub fn resolution_of(word: &str) -> Option<u32> {
    if word == "4k" || word == "uhd" {
        return Some(2160);
    }
    if let Some((width, height)) = word.split_once('x')
        && width.len() >= 3
        && width.chars().all(|letter| letter.is_ascii_digit())
    {
        return height
            .parse()
            .ok()
            .filter(|value| (240..=4320).contains(value));
    }
    let number = word.strip_suffix('p')?;
    number
        .parse()
        .ok()
        .filter(|value| (240..=4320).contains(value))
}

pub fn codec_of(word: &str) -> Option<VideoCodec> {
    match word {
        "x264" | "h264" | "h-264" | "avc" => Some(VideoCodec::H264),
        "x265" | "h265" | "h-265" | "hevc" => Some(VideoCodec::Hevc),
        "av1" => Some(VideoCodec::Av1),
        _ => None,
    }
}

pub fn codec_in(text: &str) -> Option<VideoCodec> {
    let lower = text.to_lowercase();
    if lower.contains("h.264") {
        return Some(VideoCodec::H264);
    }
    if lower.contains("h.265") {
        return Some(VideoCodec::Hevc);
    }
    None
}

pub fn origin_of(word: &str) -> Option<ReleaseOrigin> {
    if BLURAY_MARKS.contains(&word) || word.starts_with("bdrip") {
        return Some(ReleaseOrigin::Bluray);
    }
    WEB_MARKS.contains(&word).then_some(ReleaseOrigin::Web)
}

pub fn is_ten_bit(word: &str) -> bool {
    matches!(
        word,
        "10bit" | "10-bit" | "hi10" | "hi10p" | "main10" | "yuv420p10"
    )
}

pub fn language_of(word: &str) -> Option<&'static str> {
    LANGUAGES
        .iter()
        .find(|(mark, _)| *mark == word)
        .map(|(_, code)| *code)
}

pub fn leading_number(text: &str) -> Option<(u32, &str)> {
    let digits = text.chars().take_while(char::is_ascii_digit).count();
    if digits == 0 || digits > 4 {
        return None;
    }
    Some((text[..digits].parse().ok()?, &text[digits..]))
}
