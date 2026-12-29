use domain::stream::EmbedPlayback;

use super::stream_extras::SubtitleDto;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EmbedPlaybackDto {
    pub html: String,
    pub allowed_hosts: Vec<String>,
    pub frame_script: String,
    pub subtitles: Vec<SubtitleDto>,
}

impl From<&EmbedPlayback> for EmbedPlaybackDto {
    fn from(playback: &EmbedPlayback) -> Self {
        Self {
            html: playback.page.html.clone(),
            allowed_hosts: playback.page.allowed_hosts.clone(),
            frame_script: playback.page.frame_script.clone(),
            subtitles: playback.subtitles.iter().map(Into::into).collect(),
        }
    }
}

#[cfg(test)]
mod tests {
    use domain::stream::EmbedPage;

    use super::*;

    #[test]
    fn a_playback_keeps_its_page_and_hosts() {
        let dto = EmbedPlaybackDto::from(&EmbedPlayback {
            page: EmbedPage {
                html: "<html>".into(),
                allowed_hosts: vec!["a.test".into(), "b.test".into()],
                frame_script: "x".into(),
            },
            subtitles: Vec::new(),
        });
        assert_eq!(dto.allowed_hosts.len(), 2);
        assert_eq!(
            (dto.html.as_str(), dto.frame_script.as_str()),
            ("<html>", "x")
        );
    }
}
