const INVISIBLE: [char; 4] = ['\u{200e}', '\u{200f}', '\u{feff}', '\u{200b}'];

fn strip_markup(text: &str) -> String {
    let mut plain = String::new();
    let mut inside = false;
    for character in text.chars() {
        match character {
            '<' => inside = true,
            '>' if inside => inside = false,
            _ if inside => {}
            other => plain.push(other),
        }
    }
    plain
        .replace("&amp;", "&")
        .replace("&lt;", "<")
        .replace("&gt;", ">")
        .replace("&nbsp;", " ")
        .replace("&quot;", "\"")
}

fn strip_placement(text: &str) -> String {
    let mut plain = String::new();
    let mut rest = text;
    while let Some((before, tagged)) = rest.split_once("{\\") {
        let Some((_, after)) = tagged.split_once('}') else {
            break;
        };
        plain.push_str(before);
        rest = after;
    }
    plain.push_str(rest);
    plain
}

pub fn clean_line(line: &str) -> String {
    strip_markup(&strip_placement(line))
        .chars()
        .filter(|character| !INVISIBLE.contains(character))
        .collect::<String>()
        .trim()
        .to_string()
}

#[cfg(test)]
mod tests {
    use crate::streaming::Cue;

    #[test]
    fn placement_tags_are_not_shown() {
        let cue = Cue::written(0, 1, "{\\an8}<b>Halo</b>\n{\\i1}dunia{\\i0} {ya}").unwrap();
        assert_eq!(cue.text, "Halo\ndunia {ya}");
        assert_eq!(Cue::written(0, 1, "{\\an8}"), None);
        assert_eq!(Cue::written(0, 1, "a {\\b").unwrap().text, "a {\\b");
    }
}
