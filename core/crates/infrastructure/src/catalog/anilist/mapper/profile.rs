use domain::media::{Appearance, CharacterRole, Profile, VoiceActor, VoicedCharacter};

use crate::catalog::anilist::sanitize::sanitize_description;
use crate::catalog::anilist::schema::{RawAppearanceEdge, RawProfile, RawVoicedCharacter};

use super::profile_facts::profile_facts;
use super::profile_links::profile_links;
use super::summary::{is_visible, map_summary};
use super::voices::map_voices;

const NAMELESS: &str = "Tanpa nama";

fn voiced(raw: RawVoicedCharacter, role: Option<CharacterRole>) -> Option<VoicedCharacter> {
    Some(VoicedCharacter {
        id: raw.id?,
        name: raw.name?.full?,
        image_url: raw.image.and_then(|image| image.large),
        role,
    })
}

fn japanese_voice(edges: &mut [RawAppearanceEdge]) -> Option<VoiceActor> {
    edges
        .iter_mut()
        .find_map(|edge| map_voices(edge.voice_actor_roles.take()).into_iter().next())
}

fn merge(appearances: &mut Vec<Appearance>, edge: RawAppearanceEdge) {
    let Some(node) = edge.node.filter(is_visible) else {
        return;
    };
    let media = map_summary(node);
    let raw_characters = edge.characters.unwrap_or_default();
    let names: Vec<String> = raw_characters
        .iter()
        .filter_map(|character| character.name.as_ref()?.full.clone())
        .collect();
    let faces: Vec<VoicedCharacter> = raw_characters
        .into_iter()
        .filter_map(|character| voiced(character, edge.role))
        .collect();
    if let Some(existing) = appearances
        .iter_mut()
        .find(|appearance| appearance.media.id == media.id)
    {
        for name in names {
            if !existing.characters.contains(&name) {
                existing.characters.push(name);
            }
        }
        for face in faces {
            if !existing.voiced.iter().any(|known| known.id == face.id) {
                existing.voiced.push(face);
            }
        }
        existing.role = existing.role.or(edge.role);
        return;
    }
    let mut appearance = Appearance::new(media);
    appearance.role = edge.role;
    appearance.characters = names;
    appearance.voiced = faces;
    appearances.push(appearance);
}

fn merge_credit(appearances: &mut Vec<Appearance>, edge: RawAppearanceEdge) {
    let Some(node) = edge.node.filter(is_visible) else {
        return;
    };
    let credit = edge.staff_role.filter(|text| !text.trim().is_empty());
    let media = map_summary(node);
    if let Some(existing) = appearances
        .iter_mut()
        .find(|appearance| appearance.media.id == media.id)
    {
        existing.credit = existing.credit.take().or(credit);
        return;
    }
    let mut appearance = Appearance::new(media);
    appearance.credit = credit;
    appearances.push(appearance);
}

pub fn map_profile(raw: RawProfile) -> Profile {
    let facts = profile_facts(&raw);
    let description = raw.description.clone().unwrap_or_default();
    let links = profile_links(raw.site_url.as_deref(), &description);
    let mut profile = Profile::new(raw.id, raw.name.full.unwrap_or_else(|| NAMELESS.into()));
    profile.native_name = raw.name.native.filter(|name| !name.trim().is_empty());
    profile.image_url = raw
        .image
        .and_then(|image| image.large.or(image.extra_large));
    profile.description = sanitize_description(&description);
    profile.facts = facts;
    profile.links = links;
    let mut edges = raw.media.and_then(|media| media.edges).unwrap_or_default();
    profile.voice = japanese_voice(&mut edges);
    for edge in edges {
        merge(&mut profile.appearances, edge);
    }
    for edge in raw
        .staff_media
        .and_then(|media| media.edges)
        .unwrap_or_default()
    {
        merge_credit(&mut profile.appearances, edge);
    }
    profile
}
