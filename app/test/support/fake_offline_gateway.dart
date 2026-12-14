import 'package:kolektaku/data/gateways/offline_gateway.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/offline.dart';

OfflineTrackDto offlineTrack(
  String name, {
  String? language,
  bool isDefault = false,
  String text = 'Halo',
}) => OfflineTrackDto(
  name: name,
  language: language,
  isDefault: isDefault,
  cues: [
    CueDto(startMs: BigInt.from(500), endMs: BigInt.from(1500), text: text),
  ],
);

class FakeOfflineGateway implements OfflineGateway {
  Map<int, List<OfflineTrackDto>> kept = {};
  List<OfflineTrackDto> inFile = [offlineTrack('Inggris', language: 'en')];
  Object? failure;
  final List<String> asked = [];

  @override
  Future<List<OfflineTrackDto>?> stored(int downloadId) async {
    asked.add('stored:$downloadId');
    if (failure != null) throw failure!;
    return kept[downloadId];
  }

  @override
  Future<List<OfflineTrackDto>> fromPath(int downloadId, String path) async {
    asked.add('path:$downloadId:$path');
    return inFile;
  }

  @override
  Future<List<OfflineTrackDto>> fromDescriptor(
    int downloadId,
    int descriptor,
  ) async {
    asked.add('fd:$downloadId:$descriptor');
    return inFile;
  }

  Map<String, OfflineTitleDto> titles = {};

  @override
  Future<OfflineTitleDto?> title(
    MediaKindDto kind,
    MediaRefDto reference,
  ) async => titles['${kind.name}:${reference.id}'];
}
