use bridge::dto::embed::EmbedPlaybackDto;

const BRIDGE: &str = include_str!("player_bridge.js");

pub fn player_html(playback: &EmbedPlaybackDto) -> String {
    let script = format!("<head><script>{BRIDGE}</script>");
    playback.html.replacen("<head>", &script, 1)
}

pub fn player_policy(playback: &EmbedPlaybackDto) -> String {
    let frames: Vec<String> = playback
        .allowed_hosts
        .iter()
        .map(|host| format!("https://{host}"))
        .collect();
    format!(
        "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; \
         frame-src {}; frame-ancestors 'self'",
        frames.join(" ")
    )
}

#[cfg(test)]
mod tests {
    use super::*;

    fn playback() -> EmbedPlaybackDto {
        EmbedPlaybackDto {
            html: "<html><head></head><body></body></html>".into(),
            allowed_hosts: vec!["a.test".into(), "b.test".into()],
            frame_script: String::new(),
            subtitles: Vec::new(),
        }
    }

    #[test]
    fn the_bridge_is_ready_before_the_page_runs() {
        let html = player_html(&playback());
        assert!(html.starts_with("<html><head><script>"));
        assert!(html.contains("callHandler"));
        assert!(html.ends_with("</head><body></body></html>"));
    }

    #[test]
    fn only_the_hosts_of_the_player_may_be_framed() {
        let policy = player_policy(&playback());
        assert!(policy.contains("frame-src https://a.test https://b.test;"));
        assert!(policy.contains("frame-ancestors 'self'"));
    }
}
