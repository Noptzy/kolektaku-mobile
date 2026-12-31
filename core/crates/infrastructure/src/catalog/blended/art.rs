use application::ports::{BoxFuture, TitleArtSource};
use domain::error::SourceError;
use domain::film::{FilmKind, FilmRef};
use domain::media::{TitleArt, TitleTarget};

use super::extras::{CatalogExtras, DAY_SECS};
use crate::catalog::anizip::title_art;
use crate::catalog::tmdb::TmdbRef;

fn film_target(film: FilmRef) -> TmdbRef {
    match film.kind {
        FilmKind::Movie => TmdbRef::Movie(film.id),
        FilmKind::Series => TmdbRef::Show(film.id),
    }
}

fn is_complete(art: &TitleArt) -> bool {
    art.logo.is_some() && !art.wides.is_empty() && !art.posters.is_empty()
}

fn filled(art: TitleArt, spare: TitleArt) -> TitleArt {
    let either = |own: Vec<String>, other| if own.is_empty() { other } else { own };
    TitleArt {
        logo: art.logo.or(spare.logo),
        wides: either(art.wides, spare.wides),
        posters: either(art.posters, spare.posters),
    }
}

impl CatalogExtras {
    async fn anime_target(&self, id: u64) -> Result<Option<TmdbRef>, SourceError> {
        let mapped = match self.mapping(id).await {
            Ok(mapping) => self.link(id, &mapping).await,
            Err(error) => Err(error),
        };
        if let Ok(Some(target)) = mapped {
            return Ok(Some(target));
        }
        match self.searched(id, None).await {
            Some(target) => Ok(Some(target)),
            None => mapped,
        }
    }

    async fn tmdb_art(&self, target: TitleTarget) -> Result<TitleArt, SourceError> {
        if !self.tmdb.is_on() {
            return Ok(TitleArt::default());
        }
        let target = match target {
            TitleTarget::Film(film) => film_target(film),
            TitleTarget::Anime(id) => match self.anime_target(id.get()).await? {
                Some(target) => target,
                None => return Ok(TitleArt::default()),
            },
        };
        let key = format!("tmdb-images:{target:?}");
        let fetch = self.tmdb.images(target);
        self.memory.recall(&key, |_| DAY_SECS, fetch).await
    }

    async fn open_art(&self, id: u64) -> Result<TitleArt, SourceError> {
        let key = format!("open-images:{id}");
        let fetch = title_art(self.pages.as_ref(), id);
        self.memory.recall(&key, |_| DAY_SECS, fetch).await
    }

    async fn find_art(&self, target: TitleTarget) -> Result<TitleArt, SourceError> {
        let found = self.tmdb_art(target).await;
        let TitleTarget::Anime(id) = target else {
            return found;
        };
        if found.as_ref().is_ok_and(is_complete) {
            return found;
        }
        match (found, self.open_art(id.get()).await) {
            (Ok(art), Ok(open)) => Ok(filled(art, open)),
            (Err(_), open) => open,
            (found, Err(_)) if self.tmdb.is_on() => found,
            (_, failed) => failed,
        }
    }
}

impl TitleArtSource for CatalogExtras {
    fn art(&self, target: TitleTarget) -> BoxFuture<'_, Result<TitleArt, SourceError>> {
        Box::pin(self.find_art(target))
    }
}
