import '../../src/rust/api/torrent.dart' as api;
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/torrent.dart';

abstract interface class TorrentGateway {
  Future<TorrentSettingsDto> settings();

  Future<void> saveSettings(TorrentSettingsDto chosen);

  Future<List<TorrentChoiceDto>> choices({
    required MediaKindDto kind,
    required MediaRefDto reference,
    required double episode,
    required DecodersDto decoders,
    required bool cellular,
  });

  Future<TorrentPlaybackDto> start(TorrentChoiceDto choice, double episode);

  Future<TorrentStatusDto?> status();

  Future<void> stop();
}

class BridgeTorrentGateway implements TorrentGateway {
  const BridgeTorrentGateway();

  @override
  Future<TorrentSettingsDto> settings() => api.torrentSettings();

  @override
  Future<void> saveSettings(TorrentSettingsDto chosen) =>
      api.torrentSaveSettings(chosen: chosen);

  @override
  Future<List<TorrentChoiceDto>> choices({
    required MediaKindDto kind,
    required MediaRefDto reference,
    required double episode,
    required DecodersDto decoders,
    required bool cellular,
  }) => api.torrentChoices(
    kind: kind,
    reference: reference,
    episode: episode,
    decoders: decoders,
    cellular: cellular,
  );

  @override
  Future<TorrentPlaybackDto> start(TorrentChoiceDto choice, double episode) =>
      api.torrentStart(choice: choice, episode: episode);

  @override
  Future<TorrentStatusDto?> status() => api.torrentStatus();

  @override
  Future<void> stop() => api.torrentStop();
}
