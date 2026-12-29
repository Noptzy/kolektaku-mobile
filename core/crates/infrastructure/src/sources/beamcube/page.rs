use domain::film::{EmbedPage, FilmTarget};
use url::Url;

use super::urls::embed_url;

const TEMPLATE: &str = include_str!("page.html");
const FRAME_SCRIPT: &str = include_str!("frame.js");

pub fn embed_page(base_url: &str, target: FilmTarget) -> Option<EmbedPage> {
    let base = Url::parse(base_url).ok()?;
    let html = TEMPLATE
        .replace("{{address}}", &embed_url(base_url, target))
        .replace("{{origin}}", &base.origin().ascii_serialization());
    Some(EmbedPage {
        html,
        allowed_host: base.host_str()?.to_string(),
        frame_script: FRAME_SCRIPT.to_string(),
    })
}

#[cfg(test)]
mod tests {
    use domain::film::FilmRef;

    use super::*;

    fn page() -> EmbedPage {
        let movie = FilmTarget::new(FilmRef::movie(693_134), None).unwrap();
        embed_page("https://embed.beamcube.top", movie).unwrap()
    }

    #[test]
    fn the_page_is_filled_in_for_one_film() {
        let page = page();
        assert!(page.html.contains("/embed/movie/693134?autoplay=1"));
        assert!(
            page.html
                .contains(r#"origin = "https://embed.beamcube.top""#)
        );
        assert!(!page.html.contains("{{"));
        assert_eq!(page.allowed_host, "embed.beamcube.top");
    }

    #[test]
    fn the_page_offers_the_controls_the_app_uses() {
        let html = page().html;
        for control in ["open:", "play:", "pause:", "seek:", "speed:", "quality:"] {
            assert!(html.contains(control), "{control}");
        }
    }

    #[test]
    fn only_the_picture_of_the_source_stays_visible() {
        let page = page();
        assert!(
            page.frame_script
                .contains("body *{visibility:hidden!important}")
        );
        assert!(
            page.frame_script
                .contains("video{visibility:visible!important}")
        );
        assert!(!page.html.contains("allowfullscreen"));
    }

    #[test]
    fn a_picked_quality_is_kept_when_the_source_changes_it() {
        let script = page().frame_script;
        for part in ["find-media-player", "autoSelect()", "keep();"] {
            assert!(script.contains(part), "{part}");
        }
    }

    #[test]
    fn a_broken_base_address_gives_no_page() {
        let movie = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        assert!(embed_page("not an address", movie).is_none());
    }
}
