use crate::sources::support::is_slug;

const SLUG_EXTRA: [char; 2] = ['.', '_'];
const CHAPTER_MARK: &str = "-chapter-";
const OLD_NUMBER_DIGITS: usize = 5;

pub fn title_slug(id: &str) -> Option<&str> {
    let slug = match id.split_once('-') {
        Some((number, rest))
            if number.len() >= OLD_NUMBER_DIGITS
                && number.chars().all(|c| c.is_ascii_digit())
                && !rest.is_empty() =>
        {
            rest
        }
        _ => id,
    };
    is_slug(slug, &SLUG_EXTRA).then_some(slug)
}

#[derive(Debug, PartialEq)]
pub struct ChapterRef<'a> {
    pub title: &'a str,
    pub number: f64,
}

impl<'a> ChapterRef<'a> {
    pub fn read(id: &'a str) -> Option<Self> {
        let (title, tail) = id.rsplit_once(CHAPTER_MARK)?;
        let number = tail.replace('-', ".").parse::<f64>().ok()?;
        (number.is_finite() && number >= 0.0).then_some(Self {
            title: title_slug(title)?,
            number,
        })
    }

    pub fn id(title: &str, number: f64) -> String {
        format!("{title}{CHAPTER_MARK}{number}")
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn titles_saved_before_the_site_moved_still_open() {
        assert_eq!(title_slug("123213-chainsaw-man"), Some("chainsaw-man"));
        assert_eq!(title_slug("86-eighty-six"), Some("86-eighty-six"));
        assert_eq!(title_slug("chainsaw-man"), Some("chainsaw-man"));
        for bad in ["", "../x", "a/b", "-x"] {
            assert_eq!(title_slug(bad), None, "{bad}");
        }
    }

    #[test]
    fn old_and_new_chapter_ids_mean_the_same_chapter() {
        for (id, number) in [
            ("chainsaw-man-chapter-01", 1.0),
            ("chainsaw-man-chapter-10-5", 10.5),
            ("chainsaw-man-chapter-10.5", 10.5),
        ] {
            let found = ChapterRef::read(id).unwrap();
            assert_eq!((found.title, found.number), ("chainsaw-man", number));
        }
        assert_eq!(ChapterRef::id("a", 232.0), "a-chapter-232");
        assert_eq!(ChapterRef::id("a", 10.5), "a-chapter-10.5");
    }

    #[test]
    fn anything_else_is_no_chapter() {
        for bad in ["a", "a-chapter-", "a-chapter-x", "../a-chapter-1"] {
            assert_eq!(ChapterRef::read(bad), None, "{bad}");
        }
    }
}
