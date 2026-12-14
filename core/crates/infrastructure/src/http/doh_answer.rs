use std::net::IpAddr;

use serde::Deserialize;

pub const DOH_ENDPOINT: &str = "https://cloudflare-dns.com/dns-query";
const SHORTEST_TTL_SECS: u64 = 30;
const LONGEST_TTL_SECS: u64 = 3_600;
const RECORD_A: u16 = 1;
const RECORD_AAAA: u16 = 28;

#[derive(Deserialize)]
struct DnsJson {
    #[serde(rename = "Status")]
    status: u32,
    #[serde(rename = "Answer", default)]
    answer: Vec<DnsRecord>,
}

#[derive(Deserialize)]
struct DnsRecord {
    #[serde(rename = "type")]
    kind: u16,
    #[serde(rename = "TTL", default)]
    ttl: u64,
    data: String,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Answer {
    pub addresses: Vec<IpAddr>,
    pub ttl_secs: u64,
}

pub fn query_url(host: &str, record: &str) -> String {
    format!("{DOH_ENDPOINT}?name={host}&type={record}")
}

pub fn read_answer(json: &str) -> Option<Answer> {
    let parsed: DnsJson = serde_json::from_str(json).ok()?;
    if parsed.status != 0 {
        return None;
    }
    let records: Vec<(IpAddr, u64)> = parsed
        .answer
        .iter()
        .filter(|record| record.kind == RECORD_A || record.kind == RECORD_AAAA)
        .filter_map(|record| Some((record.data.parse().ok()?, record.ttl)))
        .collect();
    let ttl = records.iter().map(|(_, ttl)| *ttl).min()?;
    Some(Answer {
        addresses: records.into_iter().map(|(address, _)| address).collect(),
        ttl_secs: ttl.clamp(SHORTEST_TTL_SECS, LONGEST_TTL_SECS),
    })
}

pub fn host_matches(patterns: &[String], host: &str) -> bool {
    let host = host.trim_end_matches('.').to_lowercase();
    patterns
        .iter()
        .any(|pattern| match pattern.strip_prefix("*.") {
            Some(parent) => host.ends_with(&format!(".{parent}")),
            None => host == *pattern,
        })
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn addresses_and_the_shortest_ttl_are_read() {
        let json = r#"{"Status":0,"Answer":[
            {"name":"a.test","type":5,"TTL":20,"data":"b.test."},
            {"name":"b.test","type":1,"TTL":153,"data":"104.21.66.92"},
            {"name":"b.test","type":1,"TTL":300,"data":"172.67.158.107"}]}"#;
        let answer = read_answer(json).unwrap();
        assert_eq!(answer.addresses.len(), 2);
        assert_eq!(answer.addresses[0].to_string(), "104.21.66.92");
        assert_eq!(answer.ttl_secs, 153);
    }

    #[test]
    fn failed_or_empty_answers_give_nothing() {
        assert_eq!(read_answer(r#"{"Status":3,"Answer":[]}"#), None);
        assert_eq!(read_answer(r#"{"Status":0}"#), None);
        assert_eq!(read_answer("<html>"), None);
    }

    #[test]
    fn very_short_ttls_are_raised() {
        let json = r#"{"Status":0,"Answer":[{"type":28,"TTL":1,"data":"2606:4700::6815:13d9"}]}"#;
        assert_eq!(read_answer(json).unwrap().ttl_secs, SHORTEST_TTL_SECS);
    }

    #[test]
    fn hosts_match_exact_names_and_wildcards() {
        let patterns = vec!["site.test".to_string(), "*.site.test".to_string()];
        assert!(host_matches(&patterns, "site.test"));
        assert!(host_matches(&patterns, "v21.SITE.test."));
        assert!(!host_matches(&patterns, "othersite.test"));
        assert!(!host_matches(&[], "site.test"));
    }
}
