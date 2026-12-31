use application::ports::AnimePlayer;
use domain::error::SourceError;
use domain::stream::{AnimeTarget, EmbedPlayback};

use crate::config::SourceSettings;
use crate::sources::embed::{PageParts, embed_page};

const TEMPLATE: &str = include_str!("page.html");
const FRAME_SCRIPT: &str = include_str!("frame.js");
const OPTIONS: &str = "autoplay=1&autonext=0&episodes=0&subtitles=Indonesian";
const INNER_HOST: &str = "embed.settlar.io";

fn address(base: &str, target: AnimeTarget) -> String {
    let voice = if target.dubbed { "dub" } else { "sub" };
    format!(
        "{}/embed/ani/{}/{}/{voice}?{OPTIONS}",
        base.trim_end_matches('/'),
        target.catalog_id,
        target.episode
    )
}

pub struct AnipmPlayer {
    settings: SourceSettings,
}

impl AnipmPlayer {
    pub fn new(settings: SourceSettings) -> Self {
        Self { settings }
    }
}

impl AnimePlayer for AnipmPlayer {
    fn open(&self, target: AnimeTarget) -> Result<EmbedPlayback, SourceError> {
        if !self.settings.enabled {
            return Err(SourceError::Unavailable("anime player is off".into()));
        }
        let page = embed_page(&PageParts {
            template: TEMPLATE,
            frame_script: FRAME_SCRIPT,
            base_url: &self.settings.base_url,
            address: &address(&self.settings.base_url, target),
            inner_hosts: &[INNER_HOST],
        })
        .ok_or_else(|| SourceError::Unavailable("anime player address".into()))?;
        Ok(EmbedPlayback {
            page,
            subtitles: Vec::new(),
        })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::sources::anipm::DEFAULTS;

    fn open(dubbed: bool) -> EmbedPlayback {
        let target = AnimeTarget::new(154_587, 28.0, dubbed).unwrap();
        AnipmPlayer::new(DEFAULTS.settings()).open(target).unwrap()
    }

    #[test]
    fn an_episode_is_addressed_by_its_catalog_number_and_voice() {
        let page = open(false).page;
        assert!(page.html.contains("/embed/ani/154587/28/sub?autoplay=1"));
        assert!(page.html.contains("subtitles=Indonesian"));
        assert!(open(true).page.html.contains("/embed/ani/154587/28/dub?"));
        assert_eq!(page.allowed_hosts, vec!["ani.pm", "embed.settlar.io"]);
    }

    #[test]
    fn the_page_offers_every_control_and_hides_the_rest() {
        let page = open(false).page;
        for control in [
            "open:",
            "play:",
            "pause:",
            "seek:",
            "speed:",
            "quality:",
            "subtitle:",
        ] {
            assert!(page.html.contains(control), "{control}");
        }
        assert!(!page.html.contains("{{"));
        assert!(page.frame_script.contains("body *{visibility:hidden"));
    }

    #[test]
    fn only_the_player_frame_is_shown_never_a_frame_laid_over_it() {
        let script = open(false).page.frame_script;
        assert!(script.contains("iframe[src*='/embed/']"));
        assert!(!script.contains("\"iframe\""));
    }

    #[test]
    fn the_wanted_start_beats_the_place_the_source_remembers() {
        let html = open(false).page.html;
        assert!(html.contains("wanted = Math.max(0, Math.floor(seconds))"));
        assert!(html.contains(r#"if (off) return send("seek", { time: goal })"#));
    }

    #[test]
    fn a_switched_off_player_is_refused() {
        let mut settings = DEFAULTS.settings();
        settings.enabled = false;
        let target = AnimeTarget::new(1, 1.0, false).unwrap();
        let answer = AnipmPlayer::new(settings).open(target);
        assert!(matches!(answer, Err(SourceError::Unavailable(_))));
    }
}
