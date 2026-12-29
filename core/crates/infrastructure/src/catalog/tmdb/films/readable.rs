use domain::film::FilmCard;

pub fn is_readable(title: &str) -> bool {
    title.chars().any(|sign| sign.is_ascii_alphanumeric())
}

pub fn use_readable_titles(cards: &mut [FilmCard], english: &[FilmCard]) {
    for card in cards {
        if is_readable(&card.title) {
            continue;
        }
        let named = english
            .iter()
            .find(|other| other.reference == card.reference);
        if let Some(named) = named {
            card.title.clone_from(&named.title);
        }
    }
}

#[cfg(test)]
mod tests {
    use domain::film::FilmRef;

    use super::*;

    fn page(titles: &[(u64, &str)]) -> Vec<FilmCard> {
        titles
            .iter()
            .map(|(id, title)| FilmCard::new(FilmRef::series(*id), *title))
            .collect()
    }

    #[test]
    fn a_title_in_another_script_takes_its_english_name() {
        let mut found = page(&[
            (1, "언젠가는 슬기로울 전공의생활"),
            (2, "Perang"),
            (3, "寄生"),
        ]);
        let english = page(&[(1, "Resident Playbook"), (2, "War")]);
        use_readable_titles(&mut found, &english);
        let titles: Vec<&str> = found.iter().map(|card| card.title.as_str()).collect();
        assert_eq!(titles, vec!["Resident Playbook", "Perang", "寄生"]);
    }

    #[test]
    fn numbers_and_latin_letters_are_readable() {
        assert!(is_readable("1917") && is_readable("Amélie"));
        assert!(!is_readable("기생충"));
    }
}
