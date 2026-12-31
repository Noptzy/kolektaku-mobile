use super::credits::RawCredits;
use super::detail::RawDetail;
use super::listing::{RawFilm, RawPage};
use crate::catalog::tmdb::title::{is_readable, written};

const KEPT_LANGUAGES: [&str; 2] = ["en", "id"];

fn original(title: &Option<String>, language: &Option<String>) -> Option<String> {
    language
        .as_deref()
        .filter(|language| KEPT_LANGUAGES.contains(language))?;
    written(title.clone())
}

fn rename(title: &mut Option<String>, name: Option<String>) {
    let known = title.as_deref().is_some_and(is_readable);
    if let Some(name) = written(name).filter(|name| !known || is_readable(name)) {
        *title = Some(name);
    }
}

impl RawFilm {
    pub fn lacks_name(&self) -> bool {
        original(&self.original_title, &self.original_language).is_none()
    }

    pub fn take_name(&mut self, english: Option<&Self>) {
        let name = original(&self.original_title, &self.original_language)
            .or_else(|| english?.title.clone());
        rename(&mut self.title, name);
    }
}

impl RawPage {
    pub fn lacks_names(&self) -> bool {
        let mut shown = self
            .results
            .iter()
            .filter(|film| !film.adult && !film.is_anime());
        shown.any(RawFilm::lacks_name)
    }

    pub fn named_like(mut self, english: Option<&RawPage>) -> Self {
        for film in &mut self.results {
            let mut others = english.into_iter().flat_map(|page| &page.results);
            let other = others.find(|other| other.id == film.id);
            film.take_name(other);
        }
        self
    }
}

impl RawDetail {
    pub fn lacks_names(&self) -> bool {
        original(&self.original_title, &self.original_language).is_none()
            || !self.seasons.is_empty()
            || self.credits.as_ref().is_some_and(RawCredits::lacks_names)
            || self
                .recommendations
                .as_ref()
                .is_some_and(RawPage::lacks_names)
    }

    pub fn named_like(mut self, english: Option<&RawDetail>) -> Self {
        let name = original(&self.original_title, &self.original_language)
            .or_else(|| english?.title.clone());
        rename(&mut self.title, name);
        for season in &mut self.seasons {
            let mut others = english.into_iter().flat_map(|other| &other.seasons);
            let other = others.find(|other| other.season_number == season.season_number);
            rename(&mut season.name, other.and_then(|other| other.name.clone()));
        }
        if let (Some(credits), Some(others)) = (
            &mut self.credits,
            english.and_then(|other| other.credits.as_ref()),
        ) {
            credits.named_like(others);
        }
        let related = english.and_then(|other| other.recommendations.as_ref());
        self.recommendations = self.recommendations.map(|page| page.named_like(related));
        self
    }
}
