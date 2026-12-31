use domain::media::{ExternalLink, LinkKind};
use serde::Deserialize;

const OFFICIAL_SITE: &str = "Official Site";
const TITLE_INDEX: &str = "IMDb";
const TITLE_PAGE: &str = "https://www.imdb.com/title/";
const TITLE_MARK: &str = "tt";
const NAME_PAGE: &str = "https://www.imdb.com/name/";
const NAME_MARK: &str = "nm";

#[derive(Debug, Default, Deserialize)]
pub struct RawLinks {
    pub homepage: Option<String>,
    pub imdb_id: Option<String>,
    pub external_ids: Option<RawIds>,
}

#[derive(Debug, Deserialize)]
pub struct RawIds {
    pub imdb_id: Option<String>,
}

fn is_index_id(id: &str, mark: &str) -> bool {
    id.strip_prefix(mark)
        .is_some_and(|digits| !digits.is_empty() && digits.bytes().all(|one| one.is_ascii_digit()))
}

fn link(site: &str, url: String) -> ExternalLink {
    ExternalLink {
        site: site.into(),
        url,
        kind: LinkKind::Info,
    }
}

pub fn official_link(homepage: Option<String>) -> Option<ExternalLink> {
    homepage
        .filter(|url| url.starts_with("https://"))
        .map(|url| link(OFFICIAL_SITE, url))
}

pub fn person_links(homepage: Option<String>, ids: Option<RawIds>) -> Vec<ExternalLink> {
    let index = ids
        .and_then(|ids| ids.imdb_id)
        .filter(|id| is_index_id(id, NAME_MARK))
        .map(|id| link(TITLE_INDEX, format!("{NAME_PAGE}{id}/")));
    official_link(homepage).into_iter().chain(index).collect()
}

pub fn links_of(raw: RawLinks) -> Vec<ExternalLink> {
    let official = official_link(raw.homepage);
    let index = raw
        .imdb_id
        .or_else(|| raw.external_ids?.imdb_id)
        .filter(|id| is_index_id(id, TITLE_MARK))
        .map(|id| link(TITLE_INDEX, format!("{TITLE_PAGE}{id}/")));
    official.into_iter().chain(index).collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    fn urls(json: &str) -> Vec<String> {
        links_of(serde_json::from_str(json).unwrap())
            .into_iter()
            .map(|link| link.url)
            .collect()
    }

    #[test]
    fn a_film_links_to_its_site_and_index_page() {
        assert_eq!(
            urls(r#"{"homepage":"https://dune.test/","imdb_id":"tt15239678"}"#),
            [
                "https://dune.test/",
                "https://www.imdb.com/title/tt15239678/"
            ]
        );
    }

    #[test]
    fn a_series_finds_its_index_page_in_the_extra_ids() {
        assert_eq!(
            urls(r#"{"homepage":"","external_ids":{"imdb_id":"tt0903747"}}"#),
            ["https://www.imdb.com/title/tt0903747/"]
        );
    }

    #[test]
    fn unsafe_addresses_and_ids_are_left_out() {
        assert!(urls(r#"{"homepage":"http://a.test/","imdb_id":"tt1/../x"}"#).is_empty());
        assert!(urls("{}").is_empty());
    }
}
