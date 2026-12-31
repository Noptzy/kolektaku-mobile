use serde::Deserialize;

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RawRanking {
    pub rank: u32,
    #[serde(rename = "type")]
    pub kind: Option<String>,
    pub all_time: Option<bool>,
    pub season: Option<String>,
    pub year: Option<u16>,
}

#[derive(Debug, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct RawTag {
    pub name: String,
    pub rank: Option<u32>,
    pub is_media_spoiler: Option<bool>,
    pub is_general_spoiler: Option<bool>,
    pub is_adult: Option<bool>,
}

impl RawTag {
    pub fn is_safe(&self) -> bool {
        [
            self.is_media_spoiler,
            self.is_general_spoiler,
            self.is_adult,
        ]
        .iter()
        .all(|mark| *mark != Some(true))
    }
}
