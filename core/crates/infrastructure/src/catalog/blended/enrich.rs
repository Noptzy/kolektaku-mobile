use domain::media::{MediaDate, MediaDetail, StudioRef};

use super::story::Story;
use crate::catalog::anilist::sanitize_description;
use crate::catalog::mal_api::MalAnime;

fn readable(text: &str) -> String {
    let lines = text.replace("\r\n", "\n").replace('\n', "<br>");
    sanitize_description(&lines)
}

fn fill_date(known: &mut MediaDate, other: MediaDate) {
    if known.year.is_none() {
        *known = other;
    }
}

pub fn add_mal(detail: &mut MediaDetail, anime: MalAnime) {
    if let Some(synopsis) = anime.synopsis {
        detail.description = readable(&synopsis);
    }
    detail.summary.score = detail.summary.score.or(anime.score);
    detail.duration_minutes = detail.duration_minutes.or(anime.duration_minutes);
    fill_date(&mut detail.start_date, anime.start_date);
    fill_date(&mut detail.end_date, anime.end_date);
    if detail.studios.is_empty() {
        detail.studios = anime.studios.into_iter().map(StudioRef::named).collect();
    }
}

pub fn add_story(detail: &mut MediaDetail, story: Story) {
    if let Some(overview) = story.overview {
        detail.description = readable(&overview);
    }
    if detail.banner_url.is_none() {
        detail.banner_url = story.backdrop_url;
    }
    if detail.trailer.is_none() {
        detail.trailer = story.trailer;
    }
    let mut links = story.providers;
    links.append(&mut detail.links);
    detail.links = links;
}

#[cfg(test)]
mod tests {
    use domain::media::{
        ExternalLink, LinkKind, MediaId, MediaKind, MediaSummary, MediaTitle, Trailer, TrailerSite,
    };

    use super::*;

    fn detail() -> MediaDetail {
        let mut detail = MediaDetail::new(MediaSummary::new(
            MediaId::new(1).unwrap(),
            MediaKind::Anime,
            MediaTitle::new("X"),
        ));
        detail.description = "Lama".into();
        detail
    }

    fn link(site: &str) -> ExternalLink {
        ExternalLink {
            site: site.into(),
            url: format!("https://{site}.test/"),
            kind: LinkKind::Info,
        }
    }

    fn trailer(id: &str) -> Trailer {
        Trailer {
            site: TrailerSite::Youtube,
            video_id: id.into(),
            thumbnail_url: None,
        }
    }

    #[test]
    fn the_anime_service_gives_the_synopsis_and_fills_only_the_gaps() {
        let mut item = detail();
        item.summary.score = Some(8.0);
        add_mal(
            &mut item,
            MalAnime {
                synopsis: Some("Satu\n\nDua".into()),
                score: Some(9.0),
                duration_minutes: Some(24),
                start_date: MediaDate {
                    year: Some(2020),
                    ..MediaDate::default()
                },
                studios: vec!["Madhouse".into()],
                ..MalAnime::default()
            },
        );
        assert_eq!(item.description, "Satu<br><br>Dua");
        assert_eq!(item.summary.score, Some(8.0));
        assert_eq!(item.duration_minutes, Some(24));
        assert_eq!(item.start_date.year, Some(2020));
        assert_eq!(item.studios, vec![StudioRef::named("Madhouse")]);
    }

    #[test]
    fn known_studios_keep_their_page() {
        let mut item = detail();
        item.studios = vec![StudioRef::identified(11, "Madhouse")];
        let other = MalAnime {
            studios: vec!["Lain".into()],
            ..MalAnime::default()
        };
        add_mal(&mut item, other);
        assert_eq!(item.studios[0].id, Some(11));
        assert_eq!(item.description, "Lama");
    }

    #[test]
    fn a_story_puts_its_text_and_providers_first_and_fills_missing_art() {
        let mut item = detail();
        item.links = vec![link("resmi")];
        add_story(
            &mut item,
            Story {
                overview: Some("Baru".into()),
                backdrop_url: Some("https://img.test/b.jpg".into()),
                trailer: Some(trailer("a")),
                providers: vec![link("netflix")],
                episodes: Vec::new(),
            },
        );
        assert_eq!(item.description, "Baru");
        assert!(item.banner_url.is_some());
        assert_eq!(item.trailer, Some(trailer("a")));
        assert_eq!(item.links, vec![link("netflix"), link("resmi")]);
    }

    #[test]
    fn an_empty_story_changes_nothing_and_known_art_stays() {
        let mut item = detail();
        item.trailer = Some(trailer("punya"));
        let before = item.clone();
        add_story(&mut item, Story::default());
        assert_eq!(item, before);
        let other = Story {
            trailer: Some(trailer("lain")),
            ..Story::default()
        };
        add_story(&mut item, other);
        assert_eq!(item.trailer, Some(trailer("punya")));
    }
}
