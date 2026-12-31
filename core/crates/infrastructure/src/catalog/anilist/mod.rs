mod cache_policy;
mod catalog;
mod catalog_support;
mod covers;
mod discover;
mod family_name;
mod format_lookup;
mod format_scope;
mod graphql;
mod grouped_lists;
mod list_request;
mod mapper;
mod matching;
mod people_queries;
mod profile_fetch;
mod profile_queries;
mod queries;
mod request_cost;
mod sanitize;
mod schedule;
mod schema;
mod search_request;
mod season;
mod season_chain;
mod season_links;
mod title_cache;

#[cfg(test)]
mod catalog_cover_tests;
#[cfg(test)]
mod catalog_credit_tests;
#[cfg(test)]
mod catalog_detail_tests;
#[cfg(test)]
mod catalog_discover_tests;
#[cfg(test)]
mod catalog_error_tests;
#[cfg(test)]
mod catalog_facts_tests;
#[cfg(test)]
mod catalog_list_tests;
#[cfg(test)]
mod catalog_match_tests;
#[cfg(test)]
mod catalog_people_tests;
#[cfg(test)]
mod catalog_profile_tests;
#[cfg(test)]
mod catalog_test_support;
#[cfg(test)]
mod catalog_titles_tests;
#[cfg(test)]
mod format_lookup_tests;
#[cfg(test)]
mod grouped_lists_tests;
#[cfg(test)]
mod schedule_tests;
#[cfg(test)]
mod scope_tests;
#[cfg(test)]
mod season_chain_tests;
#[cfg(test)]
mod title_cache_tests;

pub use cache_policy::{catalog_refetch, catalog_ttl};
pub use catalog::AniListCatalog;
pub use request_cost::catalog_cost;
pub(crate) use sanitize::sanitize_description;
