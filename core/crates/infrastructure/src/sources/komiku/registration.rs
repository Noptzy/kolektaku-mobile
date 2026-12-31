use std::sync::Arc;

use application::ports::SourceProvider;
use domain::error::SourceError;

use super::source::{KOMIKU_ID, KomikuSource};
use crate::config::{Defaults, SourceSettings};
use crate::sources::registry::{Registration, SourceEnv};

pub const REGISTRATION: Registration = Registration {
    defaults: Defaults {
        id: KOMIKU_ID,
        base_url: "https://komiku.to",
        api_url: None,
        priority: 5,
        allowed_hosts: &["komiku.to", "*.komiku.to"],
        doh: false,
    },
    build,
    #[cfg(test)]
    contract: super::contract::site,
};

fn build(
    env: &SourceEnv,
    settings: &SourceSettings,
) -> Result<Arc<dyn SourceProvider>, SourceError> {
    let source = KomikuSource::new(
        env.http.clone(),
        env.clock.clone(),
        &settings.base_url,
        settings.priority,
    )?;
    Ok(Arc::new(source))
}
