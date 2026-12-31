use domain::error::SourceError;
use domain::source::{ChapterPages, ItemId, SourceDetail, Unit};

use super::ids::ChapterRef;
use super::listing::{chapter_label, item_of};
use super::model::{Chapters, Detail, Pages, read};
use crate::sources::support::{collapse, known_text};

pub fn parse_chapters(body: &str, title: &str) -> Result<Vec<Unit>, SourceError> {
    let list: Chapters = read(body, "the chapter list")?;
    let mut units: Vec<Unit> = list
        .chapters
        .iter()
        .filter(|chapter| !chapter.is_premium)
        .map(|chapter| {
            Unit::new(
                ChapterRef::id(title, chapter.number),
                chapter.number,
                chapter_label(chapter.number),
            )
        })
        .collect();
    units.sort_by(|left, right| left.number.total_cmp(&right.number));
    units.dedup_by(|left, right| left.id == right.id);
    Ok(units)
}

pub fn parse_detail(body: &str, item_id: &str, units: &[Unit]) -> Result<SourceDetail, SourceError> {
    let Detail { mut comic } = read(body, "the title")?;
    let genres = std::mem::take(&mut comic.genres);
    let others = comic.alt_titles.take().unwrap_or_default();
    let format = comic.format.take();
    let synopsis = comic.synopsis.take().unwrap_or_default();
    let mut item = item_of(comic);
    if item.title.is_empty() {
        return Err(SourceError::MarkupChanged(
            "detail title was not found".into(),
        ));
    }
    item.item_id = ItemId::new(item_id);
    if let Some(last) = units.last() {
        item.latest_label = Some(last.label.clone());
    }
    let mut detail = SourceDetail::new(item);
    detail.alternative_titles = others
        .iter()
        .map(|name| collapse(name))
        .filter(|name| !name.is_empty() && *name != detail.item.title)
        .collect();
    detail.type_text = format.and_then(|kind| known_text(&kind.name));
    detail.unit_count = (!units.is_empty()).then_some(units.len() as u32);
    detail.synopsis = collapse(&synopsis);
    detail.genres = genres.into_iter().map(|genre| genre.name).collect();
    Ok(detail)
}

pub fn parse_pages(body: &str) -> Result<ChapterPages, SourceError> {
    let mut found: Pages = read(body, "the chapter")?;
    found.pages.sort_by_key(|page| (page.page_number, page.part));
    let mut urls: Vec<String> = found.pages.into_iter().map(|page| page.src).collect();
    urls.retain(|url| url.starts_with("https://"));
    urls.dedup();
    if urls.is_empty() {
        return Err(SourceError::MarkupChanged(
            "chapter images were not found".into(),
        ));
    }
    Ok(ChapterPages::from_urls(urls))
}
