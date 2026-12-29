use super::keyed::keyed_enum;

keyed_enum! {
    HomeFocus {
        Anime => "anime",
        Manga => "manga",
        Novel => "novel",
        Film => "film",
    } default Anime
}

impl HomeFocus {
    pub fn from_old_flag(flag: Option<&str>) -> Self {
        match flag {
            Some("0") => Self::Manga,
            _ => Self::default(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn keys_round_trip_and_default_is_anime() {
        for focus in [
            HomeFocus::Anime,
            HomeFocus::Manga,
            HomeFocus::Novel,
            HomeFocus::Film,
        ] {
            assert_eq!(HomeFocus::parse(focus.key()), Some(focus));
        }
        assert_eq!(HomeFocus::default(), HomeFocus::Anime);
        assert_eq!(HomeFocus::parse("music"), None);
    }

    #[test]
    fn an_old_choice_for_comics_is_carried_over() {
        assert_eq!(HomeFocus::from_old_flag(Some("0")), HomeFocus::Manga);
        assert_eq!(HomeFocus::from_old_flag(Some("1")), HomeFocus::Anime);
        assert_eq!(HomeFocus::from_old_flag(None), HomeFocus::Anime);
    }
}
