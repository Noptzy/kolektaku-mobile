use librqbit::{DhtSessionConfig, SessionOptions};

pub fn session_options() -> SessionOptions {
    SessionOptions {
        dht: Some(DhtSessionConfig {
            persistence: None,
            ..Default::default()
        }),
        listen: None,
        disable_upload: true,
        disable_local_service_discovery: true,
        persistence: None,
        fastresume: false,
        ..Default::default()
    }
}

#[cfg(test)]
mod tests {
    use super::session_options;

    #[test]
    fn nothing_is_read_from_or_written_to_system_folders() {
        let options = session_options();
        let dht = options.dht.expect("peers are still found over DHT");
        assert!(dht.persistence.is_none());
        assert!(options.persistence.is_none());
        assert!(options.listen.is_none());
        assert!(options.disable_upload);
    }
}
