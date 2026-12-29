use std::sync::Arc;

use domain::error::SourceError;
use domain::film::{FilmKind, FilmPage, FilmShelf};

use crate::ports::FilmCatalog;

pub struct BrowseFilms {
    catalog: Arc<dyn FilmCatalog>,
}

impl BrowseFilms {
    pub fn new(catalog: Arc<dyn FilmCatalog>) -> Self {
        Self { catalog }
    }

    pub async fn execute(
        &self,
        kind: FilmKind,
        shelf: FilmShelf,
        query: &str,
        page: u32,
    ) -> Result<FilmPage, SourceError> {
        let page = page.max(1);
        let query = query.trim();
        if query.is_empty() {
            return self.catalog.shelf(kind, shelf, page).await;
        }
        self.catalog.search(kind, query.to_string(), page).await
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::film::fakes::FakeFilms;

    async fn asked(query: &str, page: u32) -> Vec<String> {
        let films = Arc::new(FakeFilms::default());
        BrowseFilms::new(films.clone())
            .execute(FilmKind::Movie, FilmShelf::Popular, query, page)
            .await
            .unwrap();
        films.asked()
    }

    #[tokio::test]
    async fn without_words_the_chosen_shelf_is_shown() {
        assert_eq!(asked("  ", 2).await, vec!["shelf Movie Popular 2"]);
    }

    #[tokio::test]
    async fn words_are_trimmed_and_searched() {
        assert_eq!(asked(" dune ", 1).await, vec!["search Movie dune 1"]);
    }

    #[tokio::test]
    async fn pages_start_at_one() {
        assert_eq!(asked("", 0).await, vec!["shelf Movie Popular 1"]);
    }
}
