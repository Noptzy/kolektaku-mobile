import '../../data/gateways/offline_gateway.dart';
import '../../platform/download_device.dart';
import '../../src/rust/dto/cues.dart';
import '../../src/rust/dto/downloads.dart';
import '../../src/rust/dto/offline.dart';
import '../../src/rust/dto/stream_extras.dart';
import 'player/cue_loading.dart';

const offlineCueScheme = 'offline';

String offlineCueUrl(int downloadId, int index) =>
    '$offlineCueScheme://$downloadId/$index';

class LocalCueBook {
  LocalCueBook({required this.gateway, required this.device});

  final OfflineGateway gateway;
  final DownloadDevice device;
  final Map<int, List<OfflineTrackDto>> _tracks = {};

  Future<List<OfflineTrackDto>> tracksOf(DownloadDto job) async {
    final known = _tracks[job.id];
    if (known != null) return known;
    final tracks = await _read(job);
    _tracks[job.id] = tracks;
    return tracks;
  }

  Future<List<OfflineTrackDto>> _read(DownloadDto job) async {
    try {
      final stored = await gateway.stored(job.id);
      if (stored != null) return stored;
      final path = job.filePath;
      if (path == null) return const [];
      if (!path.startsWith('content://')) {
        return await gateway.fromPath(job.id, path);
      }
      final descriptor = await device.openForReading(path);
      if (descriptor == null) return const [];
      return await gateway.fromDescriptor(job.id, descriptor);
    } on Object {
      return const [];
    }
  }

  List<SubtitleDto> subtitlesOf(DownloadDto job, List<OfflineTrackDto> tracks) {
    return [
      for (var index = 0; index < tracks.length; index++)
        SubtitleDto(
          label: tracks[index].name,
          language: tracks[index].language,
          variant: 'full',
          url: offlineCueUrl(job.id, index),
          isDefault: tracks[index].isDefault,
        ),
    ];
  }

  List<CueDto> cuesAt(String url) {
    final uri = Uri.tryParse(url);
    final tracks = _tracks[int.tryParse(uri?.host ?? '')] ?? const [];
    final index = int.tryParse(uri?.pathSegments.firstOrNull ?? '') ?? -1;
    return index >= 0 && index < tracks.length ? tracks[index].cues : const [];
  }

  CueLoader loader(CueLoader fallback) {
    return (request) async {
      if (Uri.tryParse(request.url)?.scheme != offlineCueScheme) {
        return fallback(request);
      }
      return CuePlanDto(
        cues: cuesAt(request.url),
        translated: false,
        failed: false,
      );
    };
  }
}
