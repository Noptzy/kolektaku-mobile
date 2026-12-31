use super::keyed::keyed_enum;
use crate::stream::{EpisodeServer, ServerVariant};

keyed_enum! {
    VoiceLanguage {
        Japanese => "ja",
        English => "en",
    } default Japanese
}

impl VoiceLanguage {
    fn speaks(self, server: &EpisodeServer) -> bool {
        let dubbed = server.variant == Some(ServerVariant::Dub);
        match (self, server.audio.as_deref()) {
            (Self::English, None) => dubbed,
            (Self::Japanese, None) => !dubbed,
            (_, Some(audio)) => audio == self.key(),
        }
    }

    pub fn first(self, mut servers: Vec<EpisodeServer>) -> Vec<EpisodeServer> {
        servers.sort_by_key(|server| !self.speaks(server));
        servers
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn servers() -> Vec<EpisodeServer> {
        vec![
            EpisodeServer::new("sub-1", "").with_variant(ServerVariant::Sub),
            EpisodeServer::new("dub-id", "")
                .with_variant(ServerVariant::Dub)
                .with_audio("id"),
            EpisodeServer::new("dub-1", "").with_variant(ServerVariant::Dub),
            EpisodeServer::new("dub-en", "")
                .with_variant(ServerVariant::Dub)
                .with_audio("en"),
            EpisodeServer::new("plain", ""),
        ]
    }

    fn order(voice: VoiceLanguage) -> Vec<String> {
        voice
            .first(servers())
            .into_iter()
            .map(|one| one.id)
            .collect()
    }

    #[test]
    fn japanese_puts_the_original_voice_first() {
        assert_eq!(
            order(VoiceLanguage::Japanese),
            ["sub-1", "plain", "dub-id", "dub-1", "dub-en"]
        );
    }

    #[test]
    fn english_puts_the_english_dub_first_and_keeps_the_rest_as_backup() {
        assert_eq!(
            order(VoiceLanguage::English),
            ["dub-1", "dub-en", "sub-1", "dub-id", "plain"]
        );
    }

    #[test]
    fn servers_without_any_voice_mark_keep_their_order() {
        let plain = vec![EpisodeServer::new("b", ""), EpisodeServer::new("a", "")];
        assert_eq!(VoiceLanguage::English.first(plain.clone()), plain);
        assert_eq!(VoiceLanguage::Japanese.first(plain.clone()), plain);
    }

    #[test]
    fn the_choice_round_trips_through_its_key() {
        for voice in [VoiceLanguage::Japanese, VoiceLanguage::English] {
            assert_eq!(VoiceLanguage::parse(voice.key()), Some(voice));
        }
        assert_eq!(VoiceLanguage::default(), VoiceLanguage::Japanese);
    }
}
