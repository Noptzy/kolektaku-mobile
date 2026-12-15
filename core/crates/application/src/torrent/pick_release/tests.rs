use domain::torrent::{TorrentFile, TorrentRelease};

use super::{Decoders, MAX_CHOICES, PickRules, pick_releases};

const GB: u64 = 1024 * 1024 * 1024;
const HASH: &str = "c9e15763f722f23e98a29decdfae341b98d53056";

fn release(title: &str, seeders: Option<u32>, size: u64) -> TorrentRelease {
    TorrentRelease {
        index: "general".into(),
        title: title.into(),
        info_hash: format!(
            "{:0>40}",
            title.len() + size.count_ones() as usize + seeders.unwrap_or(0) as usize
        ),
        size_bytes: size,
        seeders,
        trusted: false,
        best: false,
        dual_audio: false,
        public: true,
        files: Vec::new(),
        trackers: Vec::new(),
    }
}

fn rules(episode: u32) -> PickRules {
    PickRules {
        episode,
        decoders: Decoders::COMMON,
        bytes_per_sec: None,
        cellular: false,
    }
}

fn titles(picked: &[super::PickedRelease]) -> Vec<&str> {
    picked
        .iter()
        .map(|pick| pick.release.title.as_str())
        .collect()
}

#[test]
fn the_best_release_leads_then_resolution_then_seeders() {
    let mut best = release("[EMBER] Show - 03 [1080p HEVC]", None, GB);
    best.best = true;
    let picked = pick_releases(
        vec![
            release("[A] Show - 03 (720p)", Some(900), GB / 3),
            release("[B] Show - 03 (1080p)", Some(40), GB),
            release("[C] Show - 03 (1080p)", Some(300), GB),
            best,
        ],
        &rules(3),
    );
    assert_eq!(
        titles(&picked),
        [
            "[EMBER] Show - 03 [1080p HEVC]",
            "[C] Show - 03 (1080p)",
            "[B] Show - 03 (1080p)",
            "[A] Show - 03 (720p)"
        ]
    );
}

#[test]
fn quiet_private_wrong_episode_and_unplayable_releases_are_dropped() {
    let mut private = release("[P] Show - 03 (1080p)", Some(50), GB);
    private.public = false;
    let mut censored = release("[Q] Show - 03 (1080p)", Some(50), GB);
    censored.info_hash = "<redacted>".into();
    let picked = pick_releases(
        vec![
            release("[A] Show - 03 (1080p)", Some(4), GB),
            release("[B] Show - 04 (1080p)", Some(99), GB),
            release("[C] Show - 03 [1080p HEVC 10bit]", Some(99), GB),
            release("[D] Show - 03 [1080p AV1]", Some(99), GB),
            private,
            censored,
            release("[E] Show - 03 (1080p)", Some(5), GB),
        ],
        &rules(3),
    );
    assert_eq!(titles(&picked), ["[E] Show - 03 (1080p)"]);
}

#[test]
fn ten_bit_and_av1_play_where_the_phone_decodes_them() {
    let phone = Decoders {
        h264: true,
        hevc: true,
        hevc_ten_bit: true,
        av1: true,
    };
    let picked = pick_releases(
        vec![
            release("[C] Show - 03 [1080p HEVC 10bit]", Some(99), GB),
            release("[D] Show - 03 [1080p AV1]", Some(80), GB),
        ],
        &PickRules {
            decoders: phone,
            ..rules(3)
        },
    );
    assert_eq!(picked.len(), 2);
}

#[test]
fn a_batch_gives_the_file_of_the_episode() {
    let mut batch = release("[G] Show (01-12) [1080p] [Batch]", Some(60), 12 * GB);
    batch.files = (1..=12)
        .map(|episode| TorrentFile {
            path: format!("Show/[G] Show - {episode:02} [1080p].mkv"),
            size_bytes: GB,
        })
        .collect();
    let picked = pick_releases(vec![batch], &rules(7));
    let file = picked[0].file.as_ref().unwrap();
    assert!(file.path.ends_with("Show - 07 [1080p].mkv"));
    assert_eq!(picked[0].episode_bytes, GB);
}

#[test]
fn heavy_releases_wait_for_wifi_and_a_fast_enough_swarm() {
    let heavy = release("[R] Show - 03 [1080p Remux]", Some(70), 7 * GB);
    let light = release("[W] Show - 03 (1080p)", Some(70), GB + GB / 2);
    let cellular = PickRules {
        cellular: true,
        ..rules(3)
    };
    assert_eq!(
        titles(&pick_releases(
            vec![heavy.clone(), light.clone()],
            &cellular
        )),
        ["[W] Show - 03 (1080p)"]
    );
    let slow = PickRules {
        bytes_per_sec: Some(2 * 1024 * 1024),
        ..rules(3)
    };
    assert_eq!(
        titles(&pick_releases(vec![heavy.clone(), light.clone()], &slow)),
        ["[W] Show - 03 (1080p)"]
    );
    let fast = PickRules {
        bytes_per_sec: Some(20 * 1024 * 1024),
        ..rules(3)
    };
    assert_eq!(pick_releases(vec![heavy, light], &fast).len(), 2);
}

#[test]
fn at_most_five_choices_without_repeats() {
    let mut many: Vec<TorrentRelease> = (0..8)
        .map(|n| release(&format!("[G{n}] Show - 03 (1080p)"), Some(10 + n), GB))
        .collect();
    let mut twin = many[0].clone();
    twin.info_hash = HASH.into();
    many[1].info_hash = HASH.into();
    many.push(twin);
    let picked = pick_releases(many, &rules(3));
    assert_eq!(picked.len(), MAX_CHOICES);
}
