fn names_of(id: u32) -> &'static [&'static str] {
    match id {
        12 => &["Adventure"],
        14 => &["Fantasy"],
        16 => &["Animation"],
        18 => &["Drama"],
        27 => &["Horror"],
        28 => &["Action"],
        35 => &["Comedy"],
        36 => &["History"],
        37 => &["Western"],
        53 => &["Thriller"],
        80 => &["Crime"],
        99 => &["Documentary"],
        878 => &["Sci-Fi"],
        9648 => &["Mystery"],
        10402 => &["Music"],
        10749 => &["Romance"],
        10751 => &["Family"],
        10752 | 10768 => &["War"],
        10759 => &["Action", "Adventure"],
        10762 => &["Kids"],
        10765 => &["Sci-Fi", "Fantasy"],
        _ => &[],
    }
}

pub fn genre_names(ids: &[u32]) -> Vec<String> {
    let mut names: Vec<String> = Vec::new();
    for name in ids.iter().flat_map(|id| names_of(*id)) {
        if !names.iter().any(|known| known == name) {
            names.push((*name).to_owned());
        }
    }
    names
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_joined_series_genre_becomes_its_two_names_without_repeats() {
        assert_eq!(
            genre_names(&[10759, 28, 18]),
            ["Action", "Adventure", "Drama"]
        );
        assert_eq!(genre_names(&[10765]), ["Sci-Fi", "Fantasy"]);
    }

    #[test]
    fn an_unknown_number_is_left_out() {
        assert!(genre_names(&[1, 10767]).is_empty());
    }
}
