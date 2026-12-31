use std::collections::HashMap;
use std::net::{IpAddr, SocketAddr};
use std::sync::{Arc, Mutex, RwLock};

use application::ports::Clock;
use reqwest::dns::{Addrs, Name, Resolve, Resolving};
use url::Url;

use super::doh_answer::{Answer, host_matches, query_url, read_answer};
use super::{HttpClient, HttpRequest};

const DNS_JSON: &str = "application/dns-json";

pub struct DohResolver {
    lookup: Arc<dyn HttpClient>,
    clock: Arc<dyn Clock>,
    hosts: RwLock<Vec<String>>,
    cache: Mutex<HashMap<String, (Vec<IpAddr>, u64)>>,
}

impl DohResolver {
    pub fn new(lookup: Arc<dyn HttpClient>, clock: Arc<dyn Clock>) -> Self {
        Self {
            lookup,
            clock,
            hosts: RwLock::new(Vec::new()),
            cache: Mutex::new(HashMap::new()),
        }
    }

    pub fn set_hosts(&self, hosts: Vec<String>) {
        *self.hosts.write().unwrap() = hosts;
    }

    pub fn handles(&self, host: &str) -> bool {
        host_matches(&self.hosts.read().unwrap(), host)
    }

    async fn ask(&self, host: &str, record: &str) -> Option<Answer> {
        let request = HttpRequest::get(query_url(host, record)).with_header("accept", DNS_JSON);
        let response = self.lookup.send(request).await.ok()?;
        if !response.is_success() {
            return None;
        }
        read_answer(&response.body)
    }

    pub async fn addresses(&self, host: &str) -> Option<Vec<IpAddr>> {
        let now = self.clock.now_secs();
        if let Some((addresses, until)) = self.cache.lock().unwrap().get(host)
            && *until > now
        {
            return Some(addresses.clone());
        }
        let answer = match self.ask(host, "A").await {
            Some(answer) => answer,
            None => self.ask(host, "AAAA").await?,
        };
        let until = now + answer.ttl_secs;
        self.cache
            .lock()
            .unwrap()
            .insert(host.to_string(), (answer.addresses.clone(), until));
        Some(answer.addresses)
    }

    pub async fn safe_address(&self, page: &str) -> Option<String> {
        let address = Url::parse(page).ok()?;
        let host = address.host_str()?;
        if !self.handles(host) {
            return None;
        }
        let found = self.addresses(host).await?;
        found.first().map(IpAddr::to_string)
    }
}

pub struct DohDns(pub Arc<DohResolver>);

fn socket_addrs(addresses: Vec<IpAddr>) -> Addrs {
    let sockets: Vec<SocketAddr> = addresses
        .into_iter()
        .map(|address| SocketAddr::new(address, 0))
        .collect();
    Box::new(sockets.into_iter())
}

impl Resolve for DohDns {
    fn resolve(&self, name: Name) -> Resolving {
        let resolver = self.0.clone();
        let host = name.as_str().to_string();
        Box::pin(async move {
            if resolver.handles(&host)
                && let Some(addresses) = resolver.addresses(&host).await
                && !addresses.is_empty()
            {
                return Ok(socket_addrs(addresses));
            }
            let found = tokio::net::lookup_host((host.as_str(), 0)).await?;
            Ok(socket_addrs(found.map(|socket| socket.ip()).collect()))
        })
    }
}

#[cfg(test)]
mod tests;
