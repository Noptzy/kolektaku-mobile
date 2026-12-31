import '../../data/gateways/torrent_gateway.dart';
import '../../platform/device_kind.dart';
import '../../platform/device_media.dart';
import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/stream.dart';
import '../../src/rust/dto/stream_extras.dart';
import '../../src/rust/dto/torrent.dart';
import 'episode_loader.dart';
import 'watch_request.dart';

const torrentSource = 'torrent';
const torrentName = 'Torrent';
const torrentCueScheme = 'torrent://';

class TorrentChoices {
  const TorrentChoices({
    required this.enabled,
    this.metered = false,
    this.choices = const [],
    this.failed = false,
  });

  final bool enabled;
  final bool failed;
  final bool metered;
  final List<TorrentChoiceDto> choices;
}

class TorrentOffer {
  const TorrentOffer({
    this.gateway = const BridgeTorrentGateway(),
    this._device,
  });

  final TorrentGateway gateway;
  final DeviceMedia? _device;

  DeviceMedia get device => _device ?? deviceMedia();

  Future<TorrentChoices> choicesFor(
    WatchRequest request,
    double episode,
  ) async {
    try {
      return await _choices(request, episode);
    } on Object {
      return const TorrentChoices(enabled: true, failed: true);
    }
  }

  Future<TorrentChoices> _choices(WatchRequest request, double episode) async {
    final settings = await gateway.settings();
    if (!settings.enabled) return const TorrentChoices(enabled: false);
    final metered = await device.metered();
    final choices = await gateway.choices(
      kind: request.kind,
      reference: request.reference,
      episode: episode,
      decoders: await device.decoders(),
      cellular: metered,
    );
    return TorrentChoices(enabled: true, metered: metered, choices: choices);
  }
}

TorrentOffer torrentOffer = const TorrentOffer();

String megabytes(BigInt bytes) {
  final mb = bytes.toDouble() / 1048576;
  if (mb >= 1024) {
    return '${(mb / 1024).toStringAsFixed(1).replaceAll('.', ',')} GB';
  }
  return '${mb.round()} MB';
}

String torrentLabel(TorrentChoiceDto choice) {
  final parts = [
    torrentName,
    if (choice.resolution != null) '${choice.resolution}p',
    megabytes(choice.episodeBytes),
    if (choice.seeders != null) '${choice.seeders} seeder',
  ];
  return parts.join(' · ');
}

String preparingNotice(TorrentStatusDto? status) {
  if (status == null) return 'Menyiapkan torrent…';
  final speed = (status.bytesPerSec.toDouble() / 1048576).toStringAsFixed(1);
  return 'Menyiapkan torrent… ${status.peers} peer · ${speed.replaceAll('.', ',')} MB/dtk';
}

LoadedEpisode torrentEpisode({
  required TorrentPlaybackDto playback,
  required TorrentChoiceDto choice,
  required UnitDto unit,
  required Future<void> Function() release,
}) {
  final set = StreamSetDto(
    sources: [
      StreamSourceDto(
        url: playback.url,
        kind: 'file',
        quality: choice.resolution ?? 0,
        label: torrentName,
        isDefault: true,
      ),
    ],
    headers: const [],
    subtitles: [
      for (final track in playback.tracks)
        SubtitleDto(
          label: track.name,
          language: track.language,
          variant: track.dialogue ? 'full' : 'forced',
          url: '$torrentCueScheme${track.index}',
          isDefault: false,
        ),
    ],
    skips: const [],
  );
  return LoadedEpisode(
    playback: PlaybackDto(
      source: torrentSource,
      item: choice.infoHash,
      unit: unit,
      servers: [
        ServerDto(
          id: torrentSource,
          label: [
            if (choice.resolution != null) '${choice.resolution}p',
            megabytes(choice.episodeBytes),
          ].join(' · '),
        ),
      ],
      audioOptions: const [],
    ),
    stream: ResolvedStream(set: set, headers: const {}),
    serverId: torrentSource,
    release: release,
  );
}

UnitDto torrentUnit(List<UnitDto> units, double episode) {
  final known = units.where((unit) => unit.number == episode).firstOrNull;
  if (known != null) return known;
  final number = episode == episode.roundToDouble()
      ? episode.toInt().toString()
      : '$episode';
  return UnitDto(
    id: 'torrent-$number',
    number: episode,
    label: 'Episode $number',
  );
}
