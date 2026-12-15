use url::Url;

use super::registry::REGISTRATIONS;
use super::torrent_indexes::torrent_defaults;
use crate::config::SourceSettings;

fn host_of(address: &str) -> Option<String> {
    Url::parse(address).ok()?.host_str().map(str::to_lowercase)
}

pub fn doh_hosts(settings: &[SourceSettings]) -> Vec<String> {
    let mut hosts = Vec::new();
    for setting in settings.iter().filter(|setting| setting.doh) {
        let allowed = REGISTRATIONS
            .iter()
            .map(|registration| registration.defaults)
            .chain(torrent_defaults())
            .find(|defaults| defaults.id == setting.id)
            .map(|defaults| defaults.allowed_hosts)
            .unwrap_or_default();
        hosts.extend(allowed.iter().map(|host| host.to_string()));
        hosts.extend(host_of(&setting.base_url));
        hosts.extend(setting.api_url.as_deref().and_then(host_of));
    }
    hosts.sort();
    hosts.dedup();
    hosts
}

#[cfg(test)]
mod tests {
    use super::doh_hosts;
    use crate::config::SourceSettings;
    use crate::sources::registry::all_defaults;

    #[test]
    fn only_sources_flagged_for_doh_give_their_hosts() {
        let mut settings: Vec<SourceSettings> = all_defaults()
            .iter()
            .map(|defaults| defaults.settings())
            .collect();
        for setting in &mut settings {
            setting.doh = setting.id == "example";
        }
        let hosts = doh_hosts(&settings);
        assert!(!hosts.is_empty());
        let example = all_defaults()
            .into_iter()
            .find(|d| d.id == "example")
            .unwrap();
        for allowed in example.allowed_hosts {
            assert!(hosts.contains(&allowed.to_string()));
        }
        settings.iter_mut().for_each(|setting| setting.doh = false);
        assert!(doh_hosts(&settings).is_empty());
    }

    #[test]
    fn the_blocked_sites_use_doh_by_default() {
        let flagged: Vec<&str> = all_defaults()
            .into_iter()
            .filter(|defaults| defaults.doh)
            .map(|defaults| defaults.id)
            .collect();
        assert_eq!(flagged.len(), 2);
    }
}
