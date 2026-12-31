use bridge::dto::cards::{HomeSectionDto, MediaCardDto};
use bridge::dto::credits::{CharacterDto, MediaDetailDto, RelationDto};
use bridge::dto::media::{MediaKindDto, MediaRefKind, MediaSummaryDto};
use serde_json::{Value, json};

pub fn sections(found: &[HomeSectionDto]) -> Value {
    let shown: Vec<Value> = found
        .iter()
        .map(|section| json!({ "id": section.id, "cards": cards(&section.cards) }))
        .collect();
    json!(shown)
}

pub fn cards(found: &[MediaCardDto]) -> Vec<Value> {
    found
        .iter()
        .filter(|card| card.reference.kind == MediaRefKind::Catalog)
        .map(card)
        .collect()
}

fn card(card: &MediaCardDto) -> Value {
    json!({
        "id": card.reference.id,
        "title": card.title,
        "cover": card.cover_url,
        "coverHd": card.cover_hd_url,
        "synopsis": card.synopsis,
        "score": card.score,
        "year": card.year,
        "format": card.format,
        "status": card.status,
        "genres": card.genres,
        "episodes": card.unit_count,
    })
}

fn summary(media: &MediaSummaryDto) -> Value {
    json!({
        "id": media.id,
        "title": media.title_romaji,
        "cover": media.cover_url,
        "score": media.score,
        "year": media.year,
        "format": media.format,
        "status": media.status,
        "genres": media.genres,
        "episodes": media.unit_count,
    })
}

fn person(character: &CharacterDto) -> Value {
    json!({
        "name": character.name,
        "image": character.image_url,
        "voice": character.voice_actors.first().map(|actor| &actor.name),
    })
}

fn related(relations: &[RelationDto]) -> Vec<Value> {
    relations
        .iter()
        .filter(|relation| relation.media.kind == MediaKindDto::Anime)
        .map(|relation| summary(&relation.media))
        .collect()
}

fn linked<'a>(detail: &'a MediaDetailDto, wanted: &'a str) -> impl Iterator<Item = Value> + 'a {
    detail
        .relations
        .iter()
        .filter(move |relation| {
            relation.media.kind == MediaKindDto::Anime
                && relation.relation_type.eq_ignore_ascii_case(wanted)
        })
        .map(|relation| season(&relation.media))
}

fn season(media: &MediaSummaryDto) -> Value {
    json!({ "id": media.id, "title": media.title_romaji, "year": media.year })
}

fn seasons(detail: &MediaDetailDto) -> Vec<Value> {
    linked(detail, "PREQUEL")
        .chain([season(&detail.summary)])
        .chain(linked(detail, "SEQUEL"))
        .collect()
}

fn aired(detail: &MediaDetailDto) -> u32 {
    if detail.summary.status.as_deref() == Some("NOT_YET_RELEASED") {
        return 0;
    }
    match &detail.next_airing {
        Some(coming) => coming.episode.saturating_sub(1),
        None => detail.summary.unit_count.unwrap_or(0),
    }
}

fn episodes(detail: &MediaDetailDto) -> Vec<Value> {
    (1..=aired(detail))
        .map(|number| {
            let known = detail
                .episodes
                .iter()
                .find(|episode| episode.number == f64::from(number));
            json!({
                "number": number,
                "title": known.map(|episode| &episode.title),
                "image": known.and_then(|episode| episode.thumbnail_url.as_ref()),
                "story": known.and_then(|episode| episode.overview.as_ref()),
                "minutes": known.and_then(|episode| episode.minutes),
                "day": known.and_then(|episode| episode.air_day),
                "score": known.and_then(|episode| episode.score),
            })
        })
        .collect()
}

pub fn detail(detail: &MediaDetailDto) -> Value {
    let mut shown = summary(&detail.summary);
    shown["titleEnglish"] = json!(detail.summary.title_english);
    shown["banner"] = json!(detail.banner_url);
    shown["synopsis"] = json!(detail.description);
    shown["studios"] = json!(
        detail
            .studios
            .iter()
            .map(|studio| &studio.name)
            .collect::<Vec<_>>()
    );
    shown["minutes"] = json!(detail.duration_minutes);
    shown["nextEpisode"] = json!(detail.next_airing.as_ref().map(|coming| json!({
        "number": coming.episode,
        "at": coming.airing_at_secs,
    })));
    shown["seasons"] = json!(seasons(detail));
    shown["list"] = json!(episodes(detail));
    shown["cast"] = json!(detail.characters.iter().map(person).collect::<Vec<_>>());
    shown["related"] = json!(related(&detail.relations));
    shown["similar"] = json!(
        detail
            .recommendations
            .iter()
            .map(summary)
            .collect::<Vec<_>>()
    );
    shown
}
