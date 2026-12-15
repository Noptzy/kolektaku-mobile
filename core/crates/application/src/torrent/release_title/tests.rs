use domain::torrent::EpisodeSpan::{Range, Single, Whole};
use domain::torrent::ReleaseOrigin::{Bluray, Web};
use domain::torrent::VideoCodec::{Av1, H264, Hevc};
use domain::torrent::{EpisodeSpan, ReleaseOrigin, VideoCodec};

use super::parse_release_title;

type Expected = (
    &'static str,
    Option<&'static str>,
    Option<EpisodeSpan>,
    Option<u32>,
    Option<VideoCodec>,
    bool,
    Option<ReleaseOrigin>,
);

const RELEASES: [Expected; 42] = [
    (
        "[SubsPlease] Sousou no Frieren - 01 (1080p) [ABC12345].mkv",
        Some("SubsPlease"),
        Some(Single(1)),
        Some(1080),
        None,
        false,
        None,
    ),
    (
        "[SubsPlease] Kusuriya no Hitorigoto - 24 (720p) [5F2A9C11].mkv",
        Some("SubsPlease"),
        Some(Single(24)),
        Some(720),
        None,
        false,
        None,
    ),
    (
        "[SubsPlease] One Piece - 1110 (1080p) [6E3B1D22].mkv",
        Some("SubsPlease"),
        Some(Single(1110)),
        Some(1080),
        None,
        false,
        None,
    ),
    (
        "[SubsPlease] Dandadan - 05v2 (480p) [00FF00AA].mkv",
        Some("SubsPlease"),
        Some(Single(5)),
        Some(480),
        None,
        false,
        None,
    ),
    (
        "[Erai-raws] Kimetsu no Yaiba - Hashira Geiko-hen - 08 [1080p][Multiple Subtitle][9A8B7C6D].mkv",
        Some("Erai-raws"),
        Some(Single(8)),
        Some(1080),
        None,
        false,
        None,
    ),
    (
        "[Erai-raws] Shikanoko Nokonoko Koshitantan - 01 ~ 12 [1080p][Multiple Subtitle]",
        Some("Erai-raws"),
        Some(Range { first: 1, last: 12 }),
        Some(1080),
        None,
        false,
        None,
    ),
    (
        "[Erai-raws] Ore dake Level Up na Ken - 12 [720p CR WEB-DL AVC AAC][MultiSub][1A2B3C4D]",
        Some("Erai-raws"),
        Some(Single(12)),
        Some(720),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[EMBER] Frieren - Beyond Journey's End (2023) (Season 1) [BDRip] [1080p Dual Audio HEVC 10 bits DDP] (Sousou no Frieren)",
        Some("EMBER"),
        None,
        Some(1080),
        Some(Hevc),
        false,
        Some(Bluray),
    ),
    (
        "[EMBER] Oshi no Ko S02E05 [1080p] [HEVC WEBRip] (Oshi no Ko 2nd Season)",
        Some("EMBER"),
        Some(Single(5)),
        Some(1080),
        Some(Hevc),
        false,
        Some(Web),
    ),
    (
        "[Judas] Jujutsu Kaisen (Season 2) [1080p][HEVC x265 10bit][Multi-Subs] (Batch)",
        Some("Judas"),
        Some(Whole),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[Judas] Mashle - S02E03 [1080p][HEVC x265 10bit][Multi-Subs]",
        Some("Judas"),
        Some(Single(3)),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[ASW] Kaiju No. 8 - 06 [1080p HEVC x265 10Bit][AAC]",
        Some("ASW"),
        Some(Single(6)),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[ASW] Tsuki ga Michibiku Isekai Douchuu S2 - 15 [1080p HEVC x265 10Bit][AAC]",
        Some("ASW"),
        Some(Single(15)),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[Tsundere-Raws] Blue Lock - 2x03 (CR) [WEB 1080p x264 AAC].mkv",
        Some("Tsundere-Raws"),
        Some(Single(3)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[Anime Time] Hunter x Hunter (2011) [Dual Audio][BD][1080p][HEVC 10bit x265][AAC][Eng Sub] [Batch]",
        Some("Anime Time"),
        Some(Whole),
        Some(1080),
        Some(Hevc),
        true,
        Some(Bluray),
    ),
    (
        "[DKB] Mushoku Tensei - S02E13 [1080p][HEVC x265 10bit][Multi-Subs][weekly]",
        Some("DKB"),
        Some(Single(13)),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[Yameii] The Apothecary Diaries - S01E10 [English Dub] [CR WEB-DL 1080p] [ABCDEF12]",
        Some("Yameii"),
        Some(Single(10)),
        Some(1080),
        None,
        false,
        Some(Web),
    ),
    (
        "[ToonsHub] Solo Leveling E07 1080p CR WEB-DL AAC2.0 H.264 (Ore dake Level Up na Ken, Multi-Subs)",
        Some("ToonsHub"),
        Some(Single(7)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[ToonsHub] Delicious in Dungeon E12 2160p NF WEB-DL DDP5.1 H.265 (Dungeon Meshi, Multi-Subs)",
        Some("ToonsHub"),
        Some(Single(12)),
        Some(2160),
        Some(Hevc),
        false,
        Some(Web),
    ),
    (
        "Frieren.Beyond.Journeys.End.S01E05.1080p.CR.WEB-DL.AAC2.0.H.264-VARYG",
        Some("VARYG"),
        Some(Single(5)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "Spy.x.Family.S02E04.1080p.CR.WEB-DL.DUAL.AAC2.0.H.264-VARYG.mkv",
        Some("VARYG"),
        Some(Single(4)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "Chainsaw.Man.S01E01.1080p.BluRay.Remux.AVC.FLAC.2.0-Breeze",
        Some("Breeze"),
        Some(Single(1)),
        Some(1080),
        Some(H264),
        false,
        Some(Bluray),
    ),
    (
        "Bocchi.the.Rock.S01.1080p.BluRay.x265.10bit.FLAC-Vodes",
        Some("Vodes"),
        None,
        Some(1080),
        Some(Hevc),
        true,
        Some(Bluray),
    ),
    (
        "[Cerberus] Violet Evergarden [BD 1080p HEVC 10-bit OPUS] [Dual-Audio]",
        Some("Cerberus"),
        None,
        Some(1080),
        Some(Hevc),
        true,
        Some(Bluray),
    ),
    (
        "[Kawaiika-Raws] Yuru Camp S3 - 09 [1080p][AV1 10bit OPUS]",
        Some("Kawaiika-Raws"),
        Some(Single(9)),
        Some(1080),
        Some(Av1),
        true,
        None,
    ),
    (
        "[Moozzi2] Made in Abyss [ BD 1920x1080 x265-10Bit FLAC ] - TV + SP",
        Some("Moozzi2"),
        None,
        Some(1080),
        Some(Hevc),
        true,
        Some(Bluray),
    ),
    (
        "[Beatrice-Raws] Kaguya-sama wa Kokurasetai [BDRip 1920x1080 HEVC TrueHD]",
        Some("Beatrice-Raws"),
        None,
        Some(1080),
        Some(Hevc),
        false,
        Some(Bluray),
    ),
    (
        "[SCY] Cowboy Bebop (BD 1080p Hi10 FLAC) [Dual-Audio]",
        Some("SCY"),
        None,
        Some(1080),
        None,
        true,
        Some(Bluray),
    ),
    (
        "[MTBB] Mob Psycho 100 III - 12 [WEB 1080p][F00DCAFE].mkv",
        Some("MTBB"),
        Some(Single(12)),
        Some(1080),
        None,
        false,
        Some(Web),
    ),
    (
        "[Commie] Sora yori mo Tooi Basho - 13 [BD 720p AAC] [0A1B2C3D].mkv",
        Some("Commie"),
        Some(Single(13)),
        Some(720),
        None,
        false,
        Some(Bluray),
    ),
    (
        "[Ohys-Raws] Bungou Stray Dogs 5 - 11 (TBS 1280x720 x264 AAC).mp4",
        Some("Ohys-Raws"),
        Some(Single(11)),
        Some(720),
        Some(H264),
        false,
        None,
    ),
    (
        "[NanakoRaws] Shingeki no Kyojin - The Final Season Kanketsu-hen (BS 1920x1080 HEVC AAC).mkv",
        Some("NanakoRaws"),
        None,
        Some(1080),
        Some(Hevc),
        false,
        None,
    ),
    (
        "[Some-Stuffs] Pokemon Horizons - 045 (1080p) [ABCD1234]",
        Some("Some-Stuffs"),
        Some(Single(45)),
        Some(1080),
        None,
        false,
        None,
    ),
    (
        "[GJM] Ijiranaide, Nagatoro-san 2nd Attack - 03 (BD 1080p) [7B9A1E3F]",
        Some("GJM"),
        Some(Single(3)),
        Some(1080),
        None,
        false,
        Some(Bluray),
    ),
    (
        "[LostYears] Vinland Saga S2 - 01-24 (WEB 1080p x264 EAC3) [Batch]",
        Some("LostYears"),
        Some(Range { first: 1, last: 24 }),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[Anime Time] Naruto Shippuden (001-500) [Dual Audio][1080p][HEVC 10bit x265][AAC][Eng Subs]",
        Some("Anime Time"),
        Some(Range {
            first: 1,
            last: 500,
        }),
        Some(1080),
        Some(Hevc),
        true,
        None,
    ),
    (
        "[DB] Kimi ni Todoke - From Me to You [Dual Audio 10bit BD1080p][HEVC-x265]",
        Some("DB"),
        None,
        None,
        Some(Hevc),
        true,
        None,
    ),
    (
        "[Sokudo] Summertime Render [1080p BD AV1][dual audio]",
        Some("Sokudo"),
        None,
        Some(1080),
        Some(Av1),
        false,
        Some(Bluray),
    ),
    (
        "[SubsPlus+] Wind Breaker - 04 (NF WEB 1080p AVC AAC) [E4D3C2B1]",
        Some("SubsPlus+"),
        Some(Single(4)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[Glitch] Jibaku Shounen Hanako-kun - 08 [AMZN WEB 1080p x264 E-AC3]",
        Some("Glitch"),
        Some(Single(8)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[ARR] Re Zero kara Hajimeru Isekai Seikatsu S3 - 59 [ADN WEB 1080p AVC Multi-Subs]",
        Some("ARR"),
        Some(Single(59)),
        Some(1080),
        Some(H264),
        false,
        Some(Web),
    ),
    (
        "[neoHEVC] Kimi no Na wa (2016) [BD 2160p HEVC 10bit HDR FLAC][Dual-Audio]",
        Some("neoHEVC"),
        None,
        Some(2160),
        Some(Hevc),
        true,
        Some(Bluray),
    ),
];

#[test]
fn real_release_titles_are_read() {
    for (title, group, episodes, resolution, codec, ten_bit, origin) in RELEASES {
        let parsed = parse_release_title(title);
        assert_eq!(parsed.group.as_deref(), group, "group of {title}");
        assert_eq!(parsed.episodes, episodes, "episodes of {title}");
        assert_eq!(parsed.resolution, resolution, "resolution of {title}");
        assert_eq!(parsed.codec, codec, "codec of {title}");
        assert_eq!(parsed.ten_bit, ten_bit, "10-bit of {title}");
        assert_eq!(parsed.origin, origin, "origin of {title}");
    }
}

#[test]
fn dual_audio_subtitles_and_remuxes_are_marked() {
    let dual = parse_release_title(RELEASES[14].0);
    assert!(dual.dual_audio);
    assert_eq!(dual.subtitle_languages, vec!["en"]);
    assert!(parse_release_title(RELEASES[9].0).multi_subs);
    assert!(parse_release_title(RELEASES[20].0).dual_audio);
    assert!(parse_release_title(RELEASES[21].0).remux);
    assert!(!parse_release_title(RELEASES[0].0).dual_audio);
}

#[test]
fn a_title_without_marks_gives_an_empty_reading() {
    let parsed = parse_release_title("Some Show");
    assert_eq!(parsed.group, None);
    assert_eq!(parsed.episodes, None);
    assert_eq!(parsed.resolution, None);
}
