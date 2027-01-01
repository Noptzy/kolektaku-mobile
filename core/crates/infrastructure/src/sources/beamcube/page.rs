use domain::film::FilmTarget;
use domain::stream::EmbedPage;

use super::urls::embed_url;
use crate::sources::embed::{self, PageParts};

const TEMPLATE: &str = include_str!("page.html");
const FRAME_SCRIPT: &str = concat!(
    include_str!("../embed/voice.js"),
    "\n",
    include_str!("../embed/scout.js"),
    "\n",
    include_str!("../embed/hear.js"),
    "\n",
    include_str!("frame.js")
);

pub fn embed_page(base_url: &str, target: FilmTarget) -> Option<EmbedPage> {
    embed::embed_page(&PageParts {
        template: TEMPLATE,
        frame_script: FRAME_SCRIPT,
        base_url,
        address: &embed_url(base_url, target),
        inner_hosts: &[],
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
        assert_eq!(page.allowed_hosts, vec!["embed.beamcube.top"]);
    }

    #[test]
    fn the_page_offers_the_controls_the_app_uses() {
        let html = page().html;
        for control in [
            "open:", "play:", "pause:", "seek:", "speed:", "quality:", "follow:", "voice:",
        ] {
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
    fn spare_lines_are_matched_with_the_voice() {
        let page = page();
        assert!(page.frame_script.contains("event.data.follow"));
        assert!(
            page.html
                .contains(r#"callHandler("embed", "shift", data.label, data.by, data.pick)"#)
        );
    }

    #[test]
    fn talkative_scenes_are_heard_before_they_play() {
        let script = page().frame_script;
        let scout = script.find("window.kolektakuScout = { scout }").unwrap();
        let ears = script.find("window.kolektakuEars = { follow }").unwrap();
        assert!(scout < ears);
        assert!(script.contains("window.kolektakuReel = () =>"));
        assert!(script.contains("kolektakuScout.scout(versions[0] || [], sample)"));
    }

    #[test]
    fn the_spoken_language_can_be_changed() {
        let page = page();
        assert!(page.frame_script.contains("audioTracks"));
        assert!(
            page.html
                .contains(r#"callHandler("embed", "voices", data.voices)"#)
        );
    }

    #[test]
    fn a_broken_base_address_gives_no_page() {
        let movie = FilmTarget::new(FilmRef::movie(1), None).unwrap();
        assert!(embed_page("not an address", movie).is_none());
    }
}
