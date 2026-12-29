pub mod catalog;
pub mod detail;
pub mod downloads;
pub mod film;
mod greeting;
pub mod library;
pub mod matching;
pub mod ports;
pub mod prepare;
pub mod reading;
pub mod scene;
pub mod settings;
pub mod sources;
pub mod streaming;
#[cfg(any(test, feature = "testing"))]
pub mod testing;
pub mod torrent;
pub mod translation;
pub mod updates;

pub use greeting::greet;
