import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/local_cues.dart';
import 'package:kolektaku/features/watch/local_playback.dart';
import 'package:kolektaku/features/watch/local_watch_route.dart';
import 'package:kolektaku/features/watch/watch_controller.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_download_gateway.dart';
import '../../support/fake_offline_gateway.dart';
import '../downloads/download_support.dart';
import 'watch_harness.dart';

LocalEpisodeLoader loader(FakeOfflineGateway gateway) => LocalEpisodeLoader(
  downloads: [
    job(3, DownloadPhaseDto.done, episode: 2, filePath: '/data/ep2.mkv'),
    job(4, DownloadPhaseDto.done, episode: 1, filePath: 'content://media/4'),
    job(5, DownloadPhaseDto.failed, episode: 3),
  ],
  cues: LocalCueBook(gateway: gateway, device: FakeDownloadDevice()),
);

void main() {
  test(
    'a downloaded episode plays its own file with its stored subtitles',
    () async {
      final gateway = FakeOfflineGateway()
        ..kept = {
          3: [
            offlineTrack('Indonesia (terjemahan otomatis)', language: 'id'),
            offlineTrack('Inggris', language: 'en', isDefault: true),
          ],
        };
      final loaded = await loader(gateway).load(catalogRef(1), 2);
      expect(loaded.playback.source, localSource);
      expect(loaded.stream.set.sources.single.url, '/data/ep2.mkv');
      expect(loaded.stream.headers, isEmpty);
      final subtitles = loaded.stream.set.subtitles;
      expect(subtitles.map((track) => track.url), [
        'offline://3/0',
        'offline://3/1',
      ]);
      expect(subtitles.last.isDefault, isTrue);
    },
  );

  test(
    'only finished downloads of the title count as episodes, in order',
    () async {
      final local = loader(FakeOfflineGateway());
      final units = await local.unitsOrEmpty(catalogRef(1));
      expect(units.map((unit) => unit.number), [1, 2]);
      expect(units.first.label, 'Episode 1');
      await expectLater(local.load(catalogRef(1), 3), throwsStateError);
    },
  );

  testWidgets('the next episode comes from the next download', (tester) async {
    final harness = WatchHarness();
    final controller = WatchController(
      request: WatchRequest(
        reference: catalogRef(1),
        kind: MediaKindDto.anime,
        title: 'Judul',
        episode: 1,
        downloadId: 4,
      ),
      loader: loader(FakeOfflineGateway()),
      engineFactory: () => harness.engine,
      progress: harness.progress,
      pip: harness.pip,
    );
    addTearDown(controller.dispose);
    await controller.load();
    await tester.pump();
    await tester.pump();
    expect(harness.engine.opened.last.url, 'content://media/4');
    expect(controller.next!.number, 2);
    await controller.goTo(controller.next!);
    await tester.pump();
    await tester.pump();
    expect(harness.engine.opened.last.url, '/data/ep2.mkv');
    expect(controller.request.fromDownload, isTrue);
    expect(controller.next, isNull);
  });

  test('downloads of the same title are found by reference and kind', () {
    final request = WatchRequest(
      reference: catalogRef(1),
      kind: MediaKindDto.anime,
      title: 'Judul',
      episode: 1,
    );
    expect(sameTitle(job(1, DownloadPhaseDto.done), request), isTrue);
    final other = DownloadDto(
      id: 2,
      target: target(1, id: 9),
      phase: DownloadPhaseDto.done,
      progress: 1,
      bytes: BigInt.zero,
      interrupted: false,
      skips: const [],
    );
    expect(sameTitle(other, request), isFalse);
  });
}
