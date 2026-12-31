mod adopt_entries;
mod continue_list;
mod migrate_novels;

#[cfg(test)]
mod adopt_entries_tests;
#[cfg(test)]
mod continue_list_tests;
#[cfg(test)]
mod migrate_novels_tests;

pub use adopt_entries::AdoptEntries;
pub use continue_list::ContinueList;
pub use migrate_novels::{MIGRATION_FLAG, MigrateNovelEntries, NovelMigration};
