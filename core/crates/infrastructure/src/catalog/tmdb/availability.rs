use domain::media::{ExternalLink, LinkKind};

use super::schema::{RawProvider, RawProviders};

const REGION: &str = "ID";
const MAX_PROVIDERS: usize = 3;
const PAGE_HOST: &str = "https://www.themoviedb.org/";

fn slug(name: &str) -> String {
    name.chars()
        .filter(char::is_ascii_alphanumeric)
        .collect::<String>()
        .to_lowercase()
}

pub fn indonesian_providers(raw: Option<RawProviders>) -> Vec<ExternalLink> {
    let Some(region) = raw.and_then(|mut raw| raw.results.remove(REGION)) else {
        return Vec::new();
    };
    let Some(page) = region.link.filter(|link| link.starts_with(PAGE_HOST)) else {
        return Vec::new();
    };
    let mut offers: Vec<RawProvider> = [region.flatrate, region.free, region.ads]
        .into_iter()
        .flatten()
        .collect();
    offers.sort_by_key(|offer| offer.display_priority);
    let mut links: Vec<ExternalLink> = Vec::new();
    for offer in offers {
        let site = offer.provider_name.trim().to_string();
        if site.is_empty() || links.iter().any(|known| known.site == site) {
            continue;
        }
        links.push(ExternalLink {
            url: format!("{page}#{}", slug(&site)),
            site,
            kind: LinkKind::Info,
        });
    }
    links.truncate(MAX_PROVIDERS);
    links
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::catalog::tmdb::schema::RawTitle;
    use crate::fixtures;

    fn read(json: &str) -> Vec<ExternalLink> {
        indonesian_providers(Some(serde_json::from_str(json).unwrap()))
    }

    #[test]
    fn only_the_indonesian_offers_are_listed() {
        let title: RawTitle = serde_json::from_str(&fixtures::tmdb("show.json")).unwrap();
        let links = indonesian_providers(title.providers);
        assert_eq!(links.len(), 1);
        assert_eq!(links[0].site, "HBO Go");
        assert!(links[0].url.ends_with("/watch?locale=ID#hbogo"));
    }

    #[test]
    fn offers_are_ranked_without_repeats_and_kept_short() {
        let links = read(
            r#"{"results":{"ID":{"link":"https://www.themoviedb.org/tv/1/watch?locale=ID",
            "flatrate":[{"provider_name":"D","display_priority":9},{"provider_name":"B","display_priority":2}],
            "free":[{"provider_name":"A","display_priority":1}],
            "ads":[{"provider_name":"A","display_priority":1},{"provider_name":"C","display_priority":3}]}}}"#,
        );
        let sites: Vec<&str> = links.iter().map(|link| link.site.as_str()).collect();
        assert_eq!(sites, vec!["A", "B", "C"]);
    }

    #[test]
    fn a_title_nobody_offers_here_has_no_links() {
        assert!(indonesian_providers(None).is_empty());
        assert!(read(r#"{"results":{}}"#).is_empty());
        assert!(read(r#"{"results":{"ID":{"flatrate":[{"provider_name":"A"}]}}}"#).is_empty());
        assert!(
            read(r#"{"results":{"ID":{"link":"https://x.test/","free":[{"provider_name":"A"}]}}}"#)
                .is_empty()
        );
    }
}
