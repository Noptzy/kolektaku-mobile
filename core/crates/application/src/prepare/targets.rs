use domain::media::{MediaKind, MediaRef};

pub const MAX_PREPARED_DETAILS: usize = 30;

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct PrepareTarget {
    pub kind: MediaKind,
    pub media: MediaRef,
    pub with_units: bool,
}

pub type Pick = (MediaKind, MediaRef);

pub fn plan_targets(resume: &[Pick], favorites: &[Pick], featured: &[Pick]) -> Vec<PrepareTarget> {
    let mut planned: Vec<PrepareTarget> = Vec::new();
    let groups = [(resume, true), (favorites, false), (featured, false)];
    for (picks, with_units) in groups {
        for (kind, media) in picks {
            let known = planned
                .iter()
                .any(|target| target.kind == *kind && target.media == *media);
            if !known {
                planned.push(PrepareTarget {
                    kind: *kind,
                    media: media.clone(),
                    with_units,
                });
            }
        }
    }
    planned.truncate(MAX_PREPARED_DETAILS);
    planned
}

#[cfg(test)]
mod tests {
    use domain::media::MediaId;

    use super::*;

    fn pick(id: u64) -> Pick {
        (
            MediaKind::Anime,
            MediaRef::catalog(MediaId::new(id).unwrap()),
        )
    }

    #[test]
    fn titles_being_watched_come_first_with_their_episodes() {
        let planned = plan_targets(&[pick(1)], &[pick(2)], &[pick(3)]);
        let ids: Vec<bool> = planned.iter().map(|target| target.with_units).collect();
        assert_eq!(ids, vec![true, false, false]);
        assert_eq!(planned[0].media, pick(1).1);
    }

    #[test]
    fn a_title_listed_twice_is_prepared_once_in_its_first_place() {
        let planned = plan_targets(&[pick(1)], &[pick(1), pick(2)], &[pick(2)]);
        assert_eq!(planned.len(), 2);
        assert!(planned[0].with_units);
    }

    #[test]
    fn the_same_reference_in_another_kind_is_another_title() {
        let comic = (MediaKind::Manga, pick(1).1);
        let planned = plan_targets(&[pick(1)], &[comic], &[]);
        assert_eq!(planned.len(), 2);
    }

    #[test]
    fn never_more_than_thirty_details() {
        let many: Vec<Pick> = (1..=50).map(pick).collect();
        assert_eq!(plan_targets(&many, &[], &[]).len(), MAX_PREPARED_DETAILS);
    }
}
