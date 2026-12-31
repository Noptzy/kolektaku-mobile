use domain::media::{TitleArt, TitleLogo};

#[derive(Debug, Clone, PartialEq)]
pub struct TitleLogoDto {
    pub url: String,
    pub ratio: f32,
}

impl From<TitleLogo> for TitleLogoDto {
    fn from(logo: TitleLogo) -> Self {
        Self {
            url: logo.url,
            ratio: logo.ratio,
        }
    }
}

#[derive(Debug, Clone, PartialEq)]
pub struct TitleArtDto {
    pub logo: Option<TitleLogoDto>,
    pub wides: Vec<String>,
    pub posters: Vec<String>,
}

impl From<TitleArt> for TitleArtDto {
    fn from(art: TitleArt) -> Self {
        Self {
            logo: art.logo.map(Into::into),
            wides: art.wides,
            posters: art.posters,
        }
    }
}
