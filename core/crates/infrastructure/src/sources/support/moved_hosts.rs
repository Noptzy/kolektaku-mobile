use std::collections::HashMap;
use std::sync::Mutex;

use url::Url;

#[derive(Default)]
pub struct MovedHosts(Mutex<HashMap<String, String>>);

fn secure_host(address: &str) -> Option<String> {
    let page = Url::parse(address).ok()?;
    if page.scheme() != "https" {
        return None;
    }
    page.host_str().map(str::to_string)
}

impl MovedHosts {
    pub fn notice(&self, asked: &str, landed: &str) {
        let (Some(from), Some(to)) = (secure_host(asked), secure_host(landed)) else {
            return;
        };
        let mut known = self.0.lock().unwrap();
        if from == to {
            known.remove(&from);
        } else {
            known.insert(from, to);
        }
    }

    pub fn current(&self, address: &str) -> String {
        let Ok(mut page) = Url::parse(address) else {
            return address.to_string();
        };
        let known = self.0.lock().unwrap();
        let moved = page.host_str().and_then(|host| known.get(host)).cloned();
        match moved {
            Some(host) if page.set_host(Some(&host)).is_ok() => page.into(),
            _ => address.to_string(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    const OLD: &str = "https://v1.old.test/anime/1?page=2";

    #[test]
    fn a_page_follows_its_site_to_the_new_host() {
        let hosts = MovedHosts::default();
        assert_eq!(hosts.current(OLD), OLD);
        hosts.notice(OLD, "https://new.test/anime/1?page=2");
        assert_eq!(hosts.current(OLD), "https://new.test/anime/1?page=2");
        assert_eq!(hosts.current("https://x.test/a"), "https://x.test/a");
    }

    #[test]
    fn a_site_that_returns_home_is_no_longer_moved() {
        let hosts = MovedHosts::default();
        hosts.notice(OLD, "https://new.test/");
        hosts.notice(OLD, OLD);
        assert_eq!(hosts.current(OLD), OLD);
    }

    #[test]
    fn an_insecure_or_unknown_landing_is_not_trusted() {
        let hosts = MovedHosts::default();
        hosts.notice(OLD, "http://new.test/");
        hosts.notice(OLD, "");
        assert_eq!(hosts.current(OLD), OLD);
    }
}
