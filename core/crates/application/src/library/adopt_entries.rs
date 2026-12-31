use std::sync::Arc;

use domain::error::StorageError;
use domain::library::{FavoriteInput, LibraryRepository, UnitOrder};
use domain::media::{MediaKind, MediaRef, MediaSummary};

pub struct AdoptEntries<L: LibraryRepository> {
    library: Arc<L>,
}

impl<L: LibraryRepository> AdoptEntries<L> {
    pub fn new(library: Arc<L>) -> Self {
        Self { library }
    }

    pub async fn execute(
        &self,
        kind: MediaKind,
        from: &MediaRef,
        title: &MediaSummary,
    ) -> Result<usize, StorageError> {
        let to = MediaRef::catalog(title.id);
        if *from == to {
            return Ok(0);
        }
        let watched = self.history(kind, from, &to, title).await?;
        let saved = self.favorite(kind, from, &to, title).await?;
        self.order(kind, from, &to).await?;
        Ok(watched + usize::from(saved))
    }

    async fn history(
        &self,
        kind: MediaKind,
        from: &MediaRef,
        to: &MediaRef,
        title: &MediaSummary,
    ) -> Result<usize, StorageError> {
        let mut moved = 0;
        for found in self.library.history(kind).await? {
            let mut entry = found.entry;
            if entry.media != *from {
                continue;
            }
            let unit = entry.unit_number;
            let known = self.library.progress_for(kind, to, unit).await?;
            let newer =
                known.is_none_or(|known| known.entry.updated_at_secs < entry.updated_at_secs);
            if newer {
                entry.media = to.clone();
                entry.title = title.title.romaji.clone();
                entry.cover_url = title.cover_url.clone().or(entry.cover_url);
                self.library.save_progress(entry).await?;
            }
            self.library.remove_progress(kind, from, unit).await?;
            moved += 1;
        }
        Ok(moved)
    }

    async fn favorite(
        &self,
        kind: MediaKind,
        from: &MediaRef,
        to: &MediaRef,
        title: &MediaSummary,
    ) -> Result<bool, StorageError> {
        let all = self.library.favorites(kind).await?;
        let Some(old) = all.into_iter().find(|saved| saved.entry.media == *from) else {
            return Ok(false);
        };
        if !self.library.is_favorite(kind, to).await? {
            let new = FavoriteInput {
                media: to.clone(),
                kind,
                title: title.title.romaji.clone(),
                cover_url: title.cover_url.clone().or(old.entry.cover_url.clone()),
                score: title.score.or(old.entry.score),
                year: title.year.or(old.entry.year),
                format: old.entry.format.clone(),
            };
            self.library.toggle_favorite(new).await?;
        }
        self.library.toggle_favorite(old.entry).await?;
        Ok(true)
    }

    async fn order(
        &self,
        kind: MediaKind,
        from: &MediaRef,
        to: &MediaRef,
    ) -> Result<(), StorageError> {
        let wanted = self.library.unit_order(kind, from).await?;
        if wanted == UnitOrder::default() {
            return Ok(());
        }
        self.library.set_unit_order(kind, to, wanted).await?;
        self.library
            .set_unit_order(kind, from, UnitOrder::default())
            .await
    }
}
