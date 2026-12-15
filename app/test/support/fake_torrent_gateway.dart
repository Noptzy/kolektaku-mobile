import 'dart:async';

import 'package:kolektaku/data/gateways/torrent_gateway.dart';
import 'package:kolektaku/platform/device_media.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/torrent.dart';

TorrentChoiceDto torrentChoice({String hash = 'abc', int? resolution = 1080}) =>
    TorrentChoiceDto(
      index: 'best',
      title: '[G] Show - 03 (1080p).mkv',
      infoHash: hash,
      episodeBytes: BigInt.from(1468006400),
      seeders: 230,
      resolution: resolution,
      best: true,
      dualAudio: false,
      trackers: const [],
    );

class FakeTorrentGateway implements TorrentGateway {
  TorrentSettingsDto stored = const TorrentSettingsDto(
    enabled: true,
    cacheMb: 2048,
  );
  List<TorrentChoiceDto> offered = [torrentChoice()];
  final List<TorrentSettingsDto> saved = [];
  final List<bool> askedCellular = [];
  Completer<void>? gate;
  int stops = 0;
  TorrentStatusDto? now = TorrentStatusDto(
    peers: 12,
    bytesPerSec: BigInt.from(3355443),
    downloadedBytes: BigInt.zero,
    uploadedBytes: BigInt.zero,
  );

  @override
  Future<TorrentSettingsDto> settings() async => stored;

  @override
  Future<void> saveSettings(TorrentSettingsDto chosen) async {
    saved.add(chosen);
    stored = chosen;
  }

  @override
  Future<List<TorrentChoiceDto>> choices({
    required MediaKindDto kind,
    required MediaRefDto reference,
    required double episode,
    required DecodersDto decoders,
    required bool cellular,
  }) async {
    askedCellular.add(cellular);
    return offered;
  }

  @override
  Future<TorrentPlaybackDto> start(
    TorrentChoiceDto choice,
    double episode,
  ) async {
    await gate?.future;
    return TorrentPlaybackDto(
      url: 'http://127.0.0.1:4000/ep.mkv',
      fileName: 'ep.mkv',
      sizeBytes: BigInt.from(1000),
      tracks: const [
        TorrentTrackDto(
          index: 0,
          name: 'Full Subtitles',
          language: 'en',
          dialogue: true,
        ),
        TorrentTrackDto(
          index: 1,
          name: 'Signs & Songs',
          language: 'en',
          dialogue: false,
        ),
      ],
    );
  }

  @override
  Future<TorrentStatusDto?> status() async => now;

  @override
  Future<void> stop() async => stops++;
}

class FakeDeviceMedia implements DeviceMedia {
  bool onMeteredNetwork = false;

  @override
  Future<DecodersDto> decoders() async => commonDecoders;

  @override
  Future<bool> metered() async => onMeteredNetwork;
}
