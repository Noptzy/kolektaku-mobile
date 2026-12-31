use bridge::dto::cards::{HomeSectionDto, MediaCardDto};
use bridge::dto::credits::{DateDto, MediaDetailDto, NextAiringDto};
use bridge::dto::embed::EmbedPlaybackDto;
use bridge::dto::episodes::EpisodeInfoDto;
use bridge::dto::media::{MediaKindDto, MediaRefDto, MediaSummaryDto};
use bridge::error::BridgeError;
use desktop::library::{Answer, EpisodeWish, Library};

pub struct Shelf;

fn card(reference: MediaRefDto) -> MediaCardDto {
    MediaCardDto {
        reference,
        title: "Alpha".into(),
        title_english: None,
        cover_url: None,
        cover_hd_url: None,
        banner_url: None,
        synopsis: None,
        latest_label: None,
        score: Some(8.0),
        year: Some(2026),
        format: Some("TV".into()),
        status: None,
        genres: Vec::new(),
        unit_count: Some(12),
        limited: false,
        sources: Vec::new(),
    }
}

fn detail(id: u64) -> MediaDetailDto {
    let nothing = DateDto {
        year: None,
        month: None,
        day: None,
    };
    MediaDetailDto {
        summary: MediaSummaryDto {
            id,
            kind: MediaKindDto::Anime,
            title_romaji: "Alpha".into(),
            title_english: None,
            title_native: None,
            synonyms: Vec::new(),
            cover_url: None,
            cover_hd_url: None,
            banner_url: None,
            format: None,
            status: Some("RELEASING".into()),
            year: None,
            unit_count: Some(12),
            score: None,
            genres: Vec::new(),
            country_of_origin: None,
        },
        standing: None,
        fans: None,
        likes: None,
        themes: Vec::new(),
        volumes: None,
        banner_url: None,
        description: "Cerita".into(),
        studios: Vec::new(),
        source: None,
        season: None,
        start_date: nothing,
        end_date: nothing,
        duration_minutes: None,
        site_url: None,
        characters: Vec::new(),
        staff: Vec::new(),
        trailer: None,
        relations: Vec::new(),
        recommendations: Vec::new(),
        next_airing: Some(NextAiringDto {
            episode: 4,
            airing_at_secs: 9,
        }),
        episodes: vec![EpisodeInfoDto {
            number: 2.0,
            title: "Kedua".into(),
            thumbnail_url: None,
            overview: Some("Isi".into()),
            minutes: Some(24),
            air_day: Some(19_000),
            score: Some(8.5),
        }],
        links: Vec::new(),
    }
}

impl Library for Shelf {
    fn home(&self) -> Answer<'_, Vec<HomeSectionDto>> {
        let cards = vec![
            card(MediaRefDto::catalog(7)),
            card(MediaRefDto::site("situs", "alpha")),
        ];
        let id = "trending".into();
        Box::pin(async { Ok(vec![HomeSectionDto { id, cards }]) })
    }

    fn search(&self, query: String) -> Answer<'_, Vec<MediaCardDto>> {
        let mut found = card(MediaRefDto::catalog(8));
        found.title = query;
        Box::pin(async { Ok(vec![found]) })
    }

    fn anime(&self, id: u64) -> Answer<'_, MediaDetailDto> {
        Box::pin(async move {
            match id {
                7 => Ok(detail(id)),
                _ => Err(BridgeError::not_found("anime")),
            }
        })
    }

    fn translate(&self, text: String) -> Answer<'_, String> {
        Box::pin(async move { Ok(format!("id:{text}")) })
    }

    fn stream(&self, wish: EpisodeWish) -> Answer<'_, EmbedPlaybackDto> {
        let html = format!("<head></head>{} {}", wish.episode, wish.dubbed);
        Box::pin(async {
            Ok(EmbedPlaybackDto {
                html,
                allowed_hosts: vec!["video.test".into()],
                frame_script: String::new(),
                subtitles: Vec::new(),
            })
        })
    }
}
