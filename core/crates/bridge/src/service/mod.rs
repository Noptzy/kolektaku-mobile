pub mod art;
pub mod browse;
pub mod catalog_keys;
pub mod detail;
pub mod detail_stored;
pub mod downloads;
pub mod film_subtitles;
pub mod films;
pub mod follow;
pub mod highlights;
pub mod home;
pub mod home_feed;
pub mod home_locks;
pub mod home_warmup;
pub mod library;
pub mod logos;
pub mod network_state;
pub mod offline;
pub mod offline_title;
pub mod people;
pub mod play;
pub mod prepare;
pub mod prepare_targets;
pub mod scene;
pub mod schedule;
pub mod search_turns;
pub mod settings;
pub mod sources;
pub mod subtitle;
pub mod torrent;
pub mod translate;
pub mod update;

#[cfg(test)]
mod art_tests;
#[cfg(test)]
mod catalog_keys_tests;
#[cfg(test)]
mod detail_stored_tests;
#[cfg(test)]
mod downloads_tests;
#[cfg(test)]
mod films_tests;
#[cfg(test)]
mod follow_tests;
#[cfg(test)]
mod highlights_tests;
#[cfg(test)]
mod home_tests;
#[cfg(test)]
mod logos_tests;
#[cfg(test)]
mod network_state_tests;
#[cfg(test)]
mod offline_cues_tests;
#[cfg(test)]
mod offline_title_tests;
#[cfg(test)]
mod open_title_tests;
#[cfg(test)]
mod people_search_tests;
#[cfg(test)]
mod prepare_tests;
#[cfg(test)]
mod scene_tests;
#[cfg(test)]
mod schedule_tests;
#[cfg(test)]
mod service_library_tests;
#[cfg(test)]
mod service_novel_chapter_tests;
#[cfg(test)]
mod service_novel_tests;
#[cfg(test)]
pub(crate) mod service_support;
#[cfg(test)]
mod service_tests;
#[cfg(test)]
mod settings_tests;
#[cfg(test)]
mod sources_ping_tests;
#[cfg(test)]
mod subtitle_tests;
#[cfg(test)]
mod subtitle_translation_tests;
#[cfg(test)]
mod torrent_tests;
#[cfg(test)]
mod translate_tests;
#[cfg(test)]
mod update_check_tests;
#[cfg(test)]
mod update_download_tests;
#[cfg(test)]
mod update_support;
