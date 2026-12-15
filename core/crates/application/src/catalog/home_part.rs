#[derive(Debug, Clone, Copy, PartialEq, Eq, Hash)]
pub enum HomePart {
    Top,
    Rest,
    Latest,
}

impl HomePart {
    pub const ALL: [HomePart; 3] = [HomePart::Top, HomePart::Rest, HomePart::Latest];

    pub fn as_str(self) -> &'static str {
        match self {
            HomePart::Top => "top",
            HomePart::Rest => "rest",
            HomePart::Latest => "latest",
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn every_part_has_its_own_stored_name() {
        let names: Vec<&str> = HomePart::ALL.iter().map(|part| part.as_str()).collect();
        assert_eq!(names, vec!["top", "rest", "latest"]);
    }
}
