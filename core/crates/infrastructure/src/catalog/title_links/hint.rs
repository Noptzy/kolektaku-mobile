use domain::media::{MediaDetail, MediaFormat};

use crate::catalog::day::day_number;

const DAYS_APART: i64 = 10;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct TitleHint {
    pub movie: bool,
    pub query: String,
    pub year: u16,
    names: Vec<String>,
    starts: i64,
}

fn plain(name: &str) -> String {
    name.chars()
        .filter(|letter| letter.is_alphanumeric())
        .flat_map(char::to_lowercase)
        .collect()
}

impl TitleHint {
    pub fn of(detail: &MediaDetail) -> Option<Self> {
        let movie = match detail.summary.format? {
            MediaFormat::Movie => true,
            MediaFormat::Tv | MediaFormat::TvShort | MediaFormat::Ona => false,
            _ => return None,
        };
        let date = detail.start_date;
        let (year, month, day) = (date.year?, date.month?, date.day?);
        let title = &detail.summary.title;
        let names: Vec<String> = title
            .names()
            .into_iter()
            .map(plain)
            .filter(|name| !name.is_empty())
            .collect();
        Some(Self {
            movie,
            query: title.native.clone().unwrap_or(title.romaji.clone()),
            year,
            names,
            starts: day_number(&format!("{year}-{month}-{day}"))?,
        })
    }

    pub fn fits(&self, names: [Option<&str>; 2], date: Option<&str>) -> bool {
        let same_name = names
            .into_iter()
            .flatten()
            .any(|name| self.names.contains(&plain(name)));
        let same_time = date
            .and_then(day_number)
            .is_some_and(|day| (day - self.starts).abs() <= DAYS_APART);
        same_name && same_time
    }
}

#[cfg(test)]
mod tests {
    use domain::media::{MediaDate, MediaId, MediaKind, MediaSummary, MediaTitle};

    use super::*;

    fn detail(format: MediaFormat, day: Option<u8>) -> MediaDetail {
        let mut title = MediaTitle::new("Spirit Circle");
        title.native = Some("スピリットサークル".into());
        let mut summary = MediaSummary::new(MediaId::new(1).unwrap(), MediaKind::Anime, title);
        summary.format = Some(format);
        let mut detail = MediaDetail::new(summary);
        detail.start_date = MediaDate {
            year: Some(2026),
            month: Some(10),
            day,
        };
        detail
    }

    #[test]
    fn a_hint_needs_a_full_date_and_a_searchable_format() {
        let hint = TitleHint::of(&detail(MediaFormat::Tv, Some(3))).unwrap();
        assert_eq!(hint.query, "スピリットサークル");
        assert!(!hint.movie);
        assert!(
            TitleHint::of(&detail(MediaFormat::Movie, Some(3)))
                .unwrap()
                .movie
        );
        assert_eq!(TitleHint::of(&detail(MediaFormat::Tv, None)), None);
        assert_eq!(TitleHint::of(&detail(MediaFormat::Ova, Some(3))), None);
    }

    #[test]
    fn only_the_same_name_at_the_same_time_fits() {
        let hint = TitleHint::of(&detail(MediaFormat::Tv, Some(3))).unwrap();
        assert!(hint.fits([Some("Spirit-Circle!"), None], Some("2026-10-05")));
        assert!(hint.fits([None, Some("スピリットサークル")], Some("2026-10-03")));
        assert!(!hint.fits([Some("Spirit Circle 2"), None], Some("2026-10-03")));
        assert!(!hint.fits([Some("Spirit Circle"), None], Some("2025-10-03")));
        assert!(!hint.fits([Some("Spirit Circle"), None], None));
    }
}
