use std::sync::Mutex;

use domain::error::{SourceError, StorageError};
use domain::film::{
    FilmCard, FilmDetail, FilmEpisode, FilmKind, FilmMakerKind, FilmPage, FilmProfile,
    FilmProgress, FilmRef, FilmShelf, FilmSpot, FilmTarget,
};

use crate::ports::{BoxFuture, FilmCatalog, FilmHistory};

#[derive(Default)]
pub struct FakeFilms {
    asked: Mutex<Vec<String>>,
    episodes: Vec<FilmEpisode>,
}

impl FakeFilms {
    pub fn with_episodes(episodes: Vec<FilmEpisode>) -> Self {
        Self {
            episodes,
            ..Self::default()
        }
    }

    pub fn asked(&self) -> Vec<String> {
        self.asked.lock().unwrap().clone()
    }

    fn note(&self, text: String) {
        self.asked.lock().unwrap().push(text);
    }
}

impl FilmCatalog for FakeFilms {
    fn shelf(
        &self,
        kind: FilmKind,
        shelf: FilmShelf,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>> {
        self.note(format!("shelf {kind:?} {shelf:?} {page}"));
        Box::pin(async { Ok(FilmPage::default()) })
    }

    fn search(
        &self,
        kind: FilmKind,
        query: String,
        page: u32,
    ) -> BoxFuture<'_, Result<FilmPage, SourceError>> {
        self.note(format!("search {kind:?} {query} {page}"));
        Box::pin(async { Ok(FilmPage::default()) })
    }

    fn film(&self, reference: FilmRef) -> BoxFuture<'_, Result<FilmDetail, SourceError>> {
        Box::pin(async move { Ok(FilmDetail::new(FilmCard::new(reference, "Dune"))) })
    }

    fn episodes(
        &self,
        _series: u64,
        _season: u32,
    ) -> BoxFuture<'_, Result<Vec<FilmEpisode>, SourceError>> {
        Box::pin(async { Ok(self.episodes.clone()) })
    }

    fn maker(
        &self,
        kind: FilmMakerKind,
        id: u64,
    ) -> BoxFuture<'_, Result<FilmProfile, SourceError>> {
        self.note(format!("maker {kind:?} {id}"));
        Box::pin(async { Err(SourceError::NotFound("maker".into())) })
    }
}

pub struct FakeHistory(Vec<FilmProgress>);

impl FakeHistory {
    pub fn with(entries: Vec<FilmProgress>) -> Self {
        Self(entries)
    }
}

impl FilmHistory for FakeHistory {
    fn save(&self, _progress: FilmProgress) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(async { Ok(()) })
    }

    fn of(&self, _reference: FilmRef) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>> {
        Box::pin(async { Ok(self.0.clone()) })
    }

    fn recent(&self, _limit: u32) -> BoxFuture<'_, Result<Vec<FilmProgress>, StorageError>> {
        Box::pin(async { Ok(self.0.clone()) })
    }

    fn remove(&self, _target: FilmTarget) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(async { Ok(()) })
    }

    fn clear(&self) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(async { Ok(()) })
    }

    fn forget(&self, _reference: FilmRef) -> BoxFuture<'_, Result<(), StorageError>> {
        Box::pin(async { Ok(()) })
    }
}

pub fn watched(reference: FilmRef, spot: Option<(u32, u32)>, share: f64) -> FilmProgress {
    let spot = spot.map(|(season, episode)| FilmSpot { season, episode });
    FilmProgress {
        target: FilmTarget::new(reference, spot).unwrap(),
        title: "Judul".into(),
        poster_url: None,
        position_secs: 100.0 * share,
        length_secs: 100.0,
        updated_at_secs: 1,
    }
}
