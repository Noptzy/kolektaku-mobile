mod detail;
mod ids;
mod listing;
mod model;
mod registration;
mod source;
mod urls;

#[cfg(test)]
mod contract;
#[cfg(test)]
mod detail_tests;
#[cfg(test)]
mod listing_tests;
#[cfg(test)]
mod source_tests;
#[cfg(test)]
mod urls_tests;

pub use source::{KOMIKU_ID, KomikuSource};
pub use registration::REGISTRATION;
