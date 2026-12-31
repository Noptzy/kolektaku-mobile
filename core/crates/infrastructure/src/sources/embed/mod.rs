use domain::stream::EmbedPage;
use url::Url;

const CAPTIONS: &str = include_str!("captions.js");
const LIGHT: &str = include_str!("light.js");
const ARRIVAL: &str = include_str!("arrival.js");
const GREETING: &str = r#"if (window.parent === window.top) window.top.postMessage({ player: "kolektaku", event: "alive" }, "https://app.kolektaku.mobile");"#;
const END: &str = "</body>";

pub struct PageParts<'a> {
    pub template: &'a str,
    pub frame_script: &'a str,
    pub base_url: &'a str,
    pub address: &'a str,
    pub inner_hosts: &'a [&'a str],
}

pub fn embed_page(parts: &PageParts) -> Option<EmbedPage> {
    let base = Url::parse(parts.base_url).ok()?;
    let mut allowed_hosts = vec![base.host_str()?.to_string()];
    allowed_hosts.extend(parts.inner_hosts.iter().map(ToString::to_string));
    Some(EmbedPage {
        html: parts
            .template
            .replace(END, &format!("<script>\n{ARRIVAL}</script>\n{END}"))
            .replace("{{address}}", parts.address)
            .replace("{{origin}}", &base.origin().ascii_serialization()),
        allowed_hosts,
        frame_script: format!("{GREETING}\n{CAPTIONS}\n{LIGHT}\n{}", parts.frame_script),
    })
}

#[cfg(test)]
mod tests {
    use super::*;

    fn page(base_url: &str) -> Option<EmbedPage> {
        embed_page(&PageParts {
            template: "{{origin}}|{{address}}",
            frame_script: "hide();",
            base_url,
            address: "https://a.test/x",
            inner_hosts: &["b.test"],
        })
    }

    #[test]
    fn the_template_is_filled_in_and_every_host_is_named() {
        let page = page("https://a.test/").unwrap();
        assert_eq!(page.html, "https://a.test|https://a.test/x");
        assert_eq!(page.allowed_hosts, vec!["a.test", "b.test"]);
        assert!(page.frame_script.ends_with("hide();"));
        assert!(page.frame_script.contains("textTracks"));
    }

    #[test]
    fn a_page_reports_a_frame_that_never_arrives() {
        let page = embed_page(&PageParts {
            template: "<body></body>",
            frame_script: "",
            base_url: "https://a.test/",
            address: "",
            inner_hosts: &[],
        })
        .unwrap();
        assert!(page.html.contains(r#"event.origin !== "https://a.test""#));
        assert!(page.html.contains(r#"callHandler("embed", "error""#));
        assert!(page.html.ends_with("</script>\n</body>"));
        assert!(page.frame_script.contains(r#"event: "alive""#));
    }

    #[test]
    fn a_broken_address_gives_no_page() {
        assert!(page("not an address").is_none());
    }
}
