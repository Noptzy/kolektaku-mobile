use domain::error::SourceError;
use domain::source::{Genre, ItemId, SourceItem};

use super::model::{Comic, Listing, Thumbnail, read};
use crate::sources::support::{collapse, is_adult_label};

const ADULT_AGE: u8 = 18;

pub struct ListingPage {
    pub items: Vec<SourceItem>,
    pub total_pages: u32,
}

pub fn chapter_label(number: f64) -> String {
    format!("Chapter {number}")
}

fn cover_of(thumbnail: Option<Thumbnail>) -> Option<String> {
    thumbnail?
        .variants
        .into_iter()
        .filter(|(_, url)| url.starts_with("https://"))
        .max_by_key(|(size, _)| {
            let width = size.trim_start_matches(|c: char| !c.is_ascii_digit());
            width.parse::<u32>().unwrap_or_default()
        })
        .map(|(_, url)| url)
}

fn is_for_adults(comic: &Comic) -> bool {
    comic.age_rating.unwrap_or_default() >= ADULT_AGE
        || comic.genres.iter().any(|genre| is_adult_label(&genre.name))
}

pub fn item_of(comic: Comic) -> SourceItem {
    SourceItem {
        item_id: ItemId::new(comic.slug),
        title: collapse(&comic.title),
        cover_url: cover_of(comic.thumbnail),
        latest_label: comic
            .latest_chapter
            .map(|chapter| chapter_label(chapter.number)),
    }
}

pub fn parse_listing(body: &str) -> Result<ListingPage, SourceError> {
    let listing: Listing = read(body, "the listing")?;
    let items = listing
        .items
        .into_iter()
        .filter(|comic| !is_for_adults(comic) && !comic.title.trim().is_empty())
        .map(item_of)
        .collect();
    Ok(ListingPage {
        items,
        total_pages: listing.total.div_ceil(listing.per_page.max(1)).max(1),
    })
}

pub fn parse_genres(body: &str) -> Result<Vec<Genre>, SourceError> {
    let listing: Listing = read(body, "the genres")?;
    let mut offered = listing
        .filters
        .map(|filters| filters.genres)
        .unwrap_or_default();
    offered.sort_by_key(|genre| (genre.name.to_lowercase(), genre.slug.len()));
    offered.dedup_by_key(|genre| genre.name.to_lowercase());
    let genres: Vec<Genre> = offered
        .into_iter()
        .filter(|genre| !is_adult_label(&genre.slug) && !is_adult_label(&genre.name))
        .map(|genre| Genre::new(genre.slug, genre.name))
        .collect();
    if genres.is_empty() {
        return Err(SourceError::MarkupChanged("genres were not found".into()));
    }
    Ok(genres)
}
