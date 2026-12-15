import '../../src/rust/api/offline.dart' as api;
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/offline.dart';

abstract interface class OfflineGateway {
  Future<List<OfflineTrackDto>?> stored(int downloadId);

  Future<List<OfflineTrackDto>> fromPath(int downloadId, String path);

  Future<List<OfflineTrackDto>> fromDescriptor(int downloadId, int descriptor);

  Future<OfflineTitleDto?> title(MediaKindDto kind, MediaRefDto reference);
}

class BridgeOfflineGateway implements OfflineGateway {
  const BridgeOfflineGateway();

  @override
  Future<List<OfflineTrackDto>?> stored(int downloadId) =>
      api.offlineSubtitles(id: downloadId);

  @override
  Future<List<OfflineTrackDto>> fromPath(int downloadId, String path) =>
      api.offlineSubtitlesFromPath(id: downloadId, path: path);

  @override
  Future<List<OfflineTrackDto>> fromDescriptor(
    int downloadId,
    int descriptor,
  ) => api.offlineSubtitlesFromFd(id: downloadId, fd: descriptor);

  @override
  Future<OfflineTitleDto?> title(MediaKindDto kind, MediaRefDto reference) =>
      api.offlineTitle(kind: kind, reference: reference);
}
