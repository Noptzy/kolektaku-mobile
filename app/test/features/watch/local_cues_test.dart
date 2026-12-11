import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/local_cues.dart';
import 'package:kolektaku/features/watch/player/cue_loading.dart';
import 'package:kolektaku/features/watch/player/media_source.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/src/rust/dto/cues.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:video_player/video_player.dart';

import '../../support/fake_download_gateway.dart';
import '../../support/fake_offline_gateway.dart';
import '../downloads/download_support.dart';

LocalCueBook book(FakeOfflineGateway gateway, FakeDownloadDevice device) =>
    LocalCueBook(gateway: gateway, device: device);

CueRequest request(String url) => CueRequest(
  url: url,
  headers: const [],
  language: null,
  positionMs: 0,
  translate: true,
);

void main() {
  test('stored cues are used without touching the file', () async {
    final gateway = FakeOfflineGateway()
      ..kept = {
        3: [offlineTrack('Indonesia', language: 'id', isDefault: true)],
      };
    final device = FakeDownloadDevice();
    final cues = book(gateway, device);
    final done = job(3, DownloadPhaseDto.done, filePath: 'content://media/3');
    final tracks = await cues.tracksOf(done);
    expect(tracks.single.name, 'Indonesia');
    expect(device.readOpened, isEmpty);
    final subtitles = cues.subtitlesOf(done, tracks);
    expect(subtitles.single.url, 'offline://3/0');
    expect(subtitles.single.isDefault, isTrue);
  });

  test(
    'an old download in the shared folder is read through a descriptor',
    () async {
      final gateway = FakeOfflineGateway();
      final device = FakeDownloadDevice();
      final done = job(4, DownloadPhaseDto.done, filePath: 'content://media/4');
      await book(gateway, device).tracksOf(done);
      expect(device.readOpened, ['content://media/4']);
      expect(gateway.asked, ['stored:4', 'fd:4:42']);
    },
  );

  test('a file not yet moved is read by its path', () async {
    final gateway = FakeOfflineGateway();
    final done = job(
      5,
      DownloadPhaseDto.done,
      filePath: '/data/kolektaku/ep.mkv',
    );
    await book(gateway, FakeDownloadDevice()).tracksOf(done);
    expect(gateway.asked.last, 'path:5:/data/kolektaku/ep.mkv');
  });

  test('a file that cannot be read plays without subtitles', () async {
    final gateway = FakeOfflineGateway()..failure = StateError('broken');
    final done = job(6, DownloadPhaseDto.done, filePath: '/x.mkv');
    expect(await book(gateway, FakeDownloadDevice()).tracksOf(done), isEmpty);
    final gone = FakeDownloadDevice()..descriptor = null;
    final missing = job(
      7,
      DownloadPhaseDto.done,
      filePath: 'content://media/7',
    );
    expect(await book(FakeOfflineGateway(), gone).tracksOf(missing), isEmpty);
  });

  test(
    'offline addresses are answered from memory, others go online',
    () async {
      final gateway = FakeOfflineGateway()
        ..kept = {
          8: [offlineTrack('Indonesia', text: 'Halo dunia')],
        };
      final cues = book(gateway, FakeDownloadDevice());
      await cues.tracksOf(job(8, DownloadPhaseDto.done, filePath: '/a.mkv'));
      final online = <String>[];
      final load = cues.loader((asked) async {
        online.add(asked.url);
        return const CuePlanDto(cues: [], translated: false, failed: false);
      });
      final plan = await load(request('offline://8/0'));
      expect(plan.cues.single.text, 'Halo dunia');
      expect(plan.translated, isFalse);
      expect((await load(request('offline://8/9'))).cues, isEmpty);
      await load(request('https://subs.test/en.vtt'));
      expect(online, ['https://subs.test/en.vtt']);
    },
  );

  test(
    'local files open as content or file sources, the rest from the network',
    () {
      DataSourceType typeOf(String url) =>
          controllerFor(PlayableSource(url: url)).dataSourceType;
      expect(
        typeOf('content://media/external/video/1'),
        DataSourceType.contentUri,
      );
      expect(typeOf('/storage/emulated/0/Movies/ep.mkv'), DataSourceType.file);
      expect(typeOf('file:///data/ep.mkv'), DataSourceType.file);
      expect(typeOf('https://cdn.test/ep.m3u8'), DataSourceType.network);
      expect(isLocalMedia('content://a'), isTrue);
      expect(isLocalMedia('https://a'), isFalse);
    },
  );
}
