use super::FilmRef;

#[derive(Debug, Clone, PartialEq)]
pub struct FilmCard {
    pub reference: FilmRef,
    pub title: String,
    pub poster_url: Option<String>,
    pub poster_hd_url: Option<String>,
    pub backdrop_url: Option<String>,
    pub year: Option<u16>,
    pub score: Option<f32>,
    pub overview: Option<String>,
    pub genres: Vec<String>,
}

impl FilmCard {
    pub fn new(reference: FilmRef, title: impl Into<String>) -> Self {
        Self {
            reference,
            title: title.into(),
            poster_url: None,
            poster_hd_url: None,
            backdrop_url: None,
            year: None,
            score: None,
            overview: None,
            genres: Vec::new(),
        }
    }
}

#[derive(Debug, Clone, Default, PartialEq)]
pub struct FilmPage {
    pub cards: Vec<FilmCard>,
    pub has_next: bool,
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn a_new_card_only_knows_its_title() {
        let card = FilmCard::new(FilmRef::movie(693_134), "Dune");
        assert_eq!(card.title, "Dune");
        assert!(card.poster_url.is_none() && card.year.is_none() && card.score.is_none());
    }
}
