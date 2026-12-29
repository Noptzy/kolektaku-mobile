use crate::stream::SubtitleTrack;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct EmbedPage {
    pub html: String,
    pub allowed_host: String,
    pub frame_script: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct FilmPlayback {
    pub page: EmbedPage,
    pub subtitles: Vec<SubtitleTrack>,
}
