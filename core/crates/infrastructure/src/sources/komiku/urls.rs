use domain::error::SourceError;
use url::Url;

use super::ids::{ChapterRef, title_slug};
use crate::sources::support::is_slug;

const PER_PAGE: &str = "24";

#[derive(Debug, Clone)]
pub struct KomikuUrls {
    api: Url,
}

pub enum Shelf<'a> {
    Newest,
    Genre(&'a str, bool),
}

fn not_found(what: &str, value: &str) -> SourceError {
    SourceError::NotFound(format!("not a valid {what}: {value}"))
}

impl KomikuUrls {
    pub fn new(site_url: &str) -> Result<Self, SourceError> {
        let api = Url::parse(site_url)
            .ok()
            .filter(|url| matches!(url.scheme(), "http" | "https") && url.host_str().is_some())
            .ok_or_else(|| {
                SourceError::Unsupported(format!("invalid source address: {site_url}"))
            })?;
        Ok(Self { api })
    }

    pub fn listing(&self, shelf: &Shelf, page: u32) -> Result<String, SourceError> {
        let (genre, by_title) = match shelf {
            Shelf::Newest => (None, false),
            Shelf::Genre(slug, by_title) => (Some(*slug), *by_title),
        };
        let sort = if by_title { "title" } else { "latest" };
        let page = page.to_string();
        let mut asked = vec![("sort", sort), ("per_page", PER_PAGE), ("page", &page)];
        let genre = genre.map(str::to_lowercase);
        if let Some(slug) = &genre {
            if !is_slug(slug, &[]) {
                return Err(not_found("genre", slug));
            }
            asked.push(("genre", slug));
        }
        Ok(self.address("comics", &asked))
    }

    pub fn search(&self, query: &str, page: u32) -> String {
        let page = page.to_string();
        self.address("search", &[("q", query.trim()), ("page", &page)])
    }

    pub fn detail(&self, id: &str) -> Result<String, SourceError> {
        let slug = title_slug(id).ok_or_else(|| not_found("title id", id))?;
        Ok(self.address(&format!("comics/{slug}"), &[]))
    }

    pub fn chapters(&self, id: &str) -> Result<String, SourceError> {
        let slug = title_slug(id).ok_or_else(|| not_found("title id", id))?;
        Ok(self.address(&format!("comics/{slug}/chapters"), &[]))
    }

    pub fn pages(&self, id: &str) -> Result<String, SourceError> {
        let ChapterRef { title, number } =
            ChapterRef::read(id).ok_or_else(|| not_found("chapter id", id))?;
        let path = format!("comics/{title}/chapters/{number}/pages");
        Ok(self.address(&path, &[("merged", "1")]))
    }

    fn address(&self, path: &str, asked: &[(&str, &str)]) -> String {
        let mut url = self.api.clone();
        url.set_path(&format!("/api/{path}"));
        url.set_query(None);
        if !asked.is_empty() {
            url.query_pairs_mut().extend_pairs(asked);
        }
        url.into()
    }
}
