const DAYS_PER_ERA: i64 = 146_097;
const UNIX_EPOCH_DAY: i64 = 719_468;

pub fn since_epoch(day: i64) -> i64 {
    day - UNIX_EPOCH_DAY
}

pub fn date_of(since_epoch: i64) -> String {
    let shifted = since_epoch + UNIX_EPOCH_DAY;
    let era = shifted.div_euclid(DAYS_PER_ERA);
    let day_of_era = shifted.rem_euclid(DAYS_PER_ERA);
    let year_of_era =
        (day_of_era - day_of_era / 1_460 + day_of_era / 36_524 - day_of_era / 146_096) / 365;
    let day_of_year = day_of_era - (365 * year_of_era + year_of_era / 4 - year_of_era / 100);
    let shifted_month = (5 * day_of_year + 2) / 153;
    let day = day_of_year - (153 * shifted_month + 2) / 5 + 1;
    let month = if shifted_month < 10 {
        shifted_month + 3
    } else {
        shifted_month - 9
    };
    let year = year_of_era + era * 400 + i64::from(month <= 2);
    format!("{year:04}-{month:02}-{day:02}")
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
        assert_eq!(date_of(0), "1970-01-01");
    }

    #[test]
    fn a_day_can_be_written_back_as_its_date() {
        for date in ["1999-12-31", "2024-02-29", "2026-12-31", "2027-03-01"] {
            let day = day_number(date).map(since_epoch).unwrap();
            assert_eq!(date_of(day), date);
        }
    }

    #[test]
    fn anything_that_is_not_a_full_date_is_refused() {
        for text in ["", "2024", "2024-05", "2024-13-01", "2024-01-40", "a-b-c"] {
            assert_eq!(day_number(text), None, "{text}");
        }
    }
}
