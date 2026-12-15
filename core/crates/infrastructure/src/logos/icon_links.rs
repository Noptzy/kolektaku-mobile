use scraper::{Html, Selector};
use serde::Deserialize;
use url::Url;

pub const MIN_ICON_PX: u32 = 64;
const APPLE_TOUCH_DEFAULT_PX: u32 = 180;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct IconCandidate {
    pub url: String,
    pub size: u32,
}

#[derive(Debug, Default, PartialEq, Eq)]
pub struct PageIcons {
    pub icons: Vec<IconCandidate>,
    pub manifest: Option<String>,
}

#[derive(Deserialize)]
struct Manifest {
    #[serde(default)]
    icons: Vec<ManifestIcon>,
}

#[derive(Deserialize)]
struct ManifestIcon {
    src: String,
    #[serde(default)]
    sizes: String,
}

fn largest_side(sizes: &str) -> u32 {
    sizes
        .split_whitespace()
        .filter_map(|size| size.split(['x', 'X']).next()?.parse().ok())
        .max()
        .unwrap_or(0)
}

fn resolve(base: &Url, href: &str) -> Option<String> {
    base.join(href.trim()).ok().map(String::from)
}

pub fn page_icons(html: &str, page_url: &str) -> PageIcons {
    let Ok(base) = Url::parse(page_url) else {
        return PageIcons::default();
    };
    let document = Html::parse_document(html);
    let Ok(links) = Selector::parse("link[rel][href]") else {
        return PageIcons::default();
    };
    let mut found = PageIcons::default();
    for link in document.select(&links) {
        let rel = link.value().attr("rel").unwrap_or_default().to_lowercase();
        let Some(url) = link
            .value()
            .attr("href")
            .and_then(|href| resolve(&base, href))
        else {
            continue;
        };
        let words: Vec<&str> = rel.split_whitespace().collect();
        if words.contains(&"manifest") {
            found.manifest.get_or_insert(url);
            continue;
        }
        let apple = rel.contains("apple-touch-icon");
        if !apple && !words.contains(&"icon") {
            continue;
        }
        let stated = largest_side(link.value().attr("sizes").unwrap_or_default());
        let size = if stated == 0 && apple {
            APPLE_TOUCH_DEFAULT_PX
        } else {
            stated
        };
        found.icons.push(IconCandidate { url, size });
    }
    found
}

pub fn manifest_icons(json: &str, manifest_url: &str) -> Vec<IconCandidate> {
    let (Ok(base), Ok(manifest)) = (
        Url::parse(manifest_url),
        serde_json::from_str::<Manifest>(json),
    ) else {
        return Vec::new();
    };
    manifest
        .icons
        .into_iter()
        .filter_map(|icon| {
            Some(IconCandidate {
                url: resolve(&base, &icon.src)?,
                size: largest_side(&icon.sizes),
            })
        })
        .collect()
}

pub fn favicon_of(page_url: &str) -> Option<String> {
    let base = Url::parse(page_url).ok()?;
    resolve(&base, "/favicon.ico")
}

pub fn best_icon(candidates: &[IconCandidate]) -> Option<&IconCandidate> {
    let sharp = candidates
        .iter()
        .filter(|candidate| candidate.size >= MIN_ICON_PX)
        .min_by_key(|candidate| candidate.size);
    sharp.or_else(|| candidates.iter().max_by_key(|candidate| candidate.size))
}

#[cfg(test)]
mod tests;
