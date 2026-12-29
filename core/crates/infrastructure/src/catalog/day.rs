const DAYS_PER_ERA: i64 = 146_097;
const UNIX_EPOCH_DAY: i64 = 719_468;

pub fn since_epoch(day: i64) -> i64 {
    day - UNIX_EPOCH_DAY
}

pub fn day_number(date: &str) -> Option<i64> {
    let mut parts = date.trim().splitn(3, '-');
    let year: i64 = parts.next()?.parse().ok()?;
    let month: i64 = parts.next()?.parse().ok()?;
    let day: i64 = parts.next()?.parse().ok()?;
    if !(1..=12).contains(&month) || !(1..=31).contains(&day) {
        return None;
    }
    let shifted_year = if month <= 2 { year - 1 } else { year };
    let era = shifted_year.div_euclid(400);
    let year_of_era = shifted_year.rem_euclid(400);
    let day_of_year = (153 * ((month + 9) % 12) + 2) / 5 + day - 1;
    let day_of_era = year_of_era * 365 + year_of_era / 4 - year_of_era / 100 + day_of_year;
    Some(era * DAYS_PER_ERA + day_of_era)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn between(first: &str, second: &str) -> i64 {
        day_number(second).unwrap() - day_number(first).unwrap()
    }

    #[test]
    fn days_are_counted_across_months_years_and_leap_days() {
        assert_eq!(between("2026-01-16", "2026-01-23"), 7);
        assert_eq!(between("2023-12-31", "2024-01-01"), 1);
        assert_eq!(between("2024-02-28", "2024-03-01"), 2);
        assert_eq!(between("2023-02-28", "2023-03-01"), 1);
        assert_eq!(between("1999-10-20", "2026-10-20"), 9862);
    }

    #[test]
    fn the_epoch_is_day_zero() {
        assert_eq!(day_number("1970-01-02").map(since_epoch), Some(1));
    }

    #[test]
    fn anything_that_is_not_a_full_date_is_refused() {
        for text in ["", "2024", "2024-05", "2024-13-01", "2024-01-40", "a-b-c"] {
            assert_eq!(day_number(text), None, "{text}");
        }
    }
}
