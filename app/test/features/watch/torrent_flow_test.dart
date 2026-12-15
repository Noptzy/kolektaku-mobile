import 'package:flutter/widgets.dart';

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/torrent_offer.dart';
import 'package:kolektaku/features/watch/watch_controller.dart';
import 'package:kolektaku/features/watch/watch_labels.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/src/rust/dto/torrent.dart';

import '../../support/fake_torrent_gateway.dart';
import 'watch_fixtures.dart';
import 'watch_harness.dart';

void main() {
  late FakeTorrentGateway gateway;

  setUp(() {
    gateway = FakeTorrentGateway();
    torrentOffer = TorrentOffer(gateway: gateway, device: FakeDeviceMedia());
  });

  tearDown(() => torrentOffer = const TorrentOffer());

  test('a torrent row says resolution, size and seeders', () {
    expect(
      torrentLabel(torrentChoice()),
      'Torrent · 1080p · 1,4 GB · 230 seeder',
    );
    expect(megabytes(BigInt.from(733 * 1048576)), '733 MB');
    expect(preparingNotice(null), 'Menyiapkan torrent…');
    final status = TorrentStatusDto(
      peers: 12,
      bytesPerSec: BigInt.from(3355443),
      downloadedBytes: BigInt.zero,
      uploadedBytes: BigInt.zero,
    );
    expect(preparingNotice(status), 'Menyiapkan torrent… 12 peer · 3,2 MB/dtk');
  });

  test(
    'the torrent file plays from the local address with its subtitle tracks',
    () {
      final episode = torrentEpisode(
        playback: TorrentPlaybackDto(
          url: 'http://127.0.0.1:1/a.mkv',
          fileName: 'a.mkv',
          sizeBytes: BigInt.one,
          tracks: const [
            TorrentTrackDto(
              index: 0,
              name: 'Signs',
              language: 'en',
              dialogue: false,
            ),
          ],
        ),
        choice: torrentChoice(),
        unit: const UnitDto(id: 'u', number: 3, label: 'Episode 3'),
        release: () async {},
      );
      expect(episode.playback.source, torrentSource);
      expect(episode.stream.set.sources.single.url, 'http://127.0.0.1:1/a.mkv');
      expect(episode.stream.set.subtitles.single.url, 'torrent://0');
      expect(episode.stream.set.subtitles.single.variant, 'forced');
      expect(episode.release, isNotNull);
      expect(playingParts(episode, const {}), (
        source: 'Torrent',
        server: '1080p · 1,4 GB',
      ));
    },
  );

  testWidgets(
    'choosing a torrent switches playback, shows its progress and stops it on close',
    (tester) async {
      final harness = WatchHarness();
      final controller = WatchController(
        request: WatchRequest(
          reference: reference,
          kind: MediaKindDto.anime,
          title: 'Judul',
          episode: 1,
        ),
        loader: harness.loader,
        engineFactory: () => harness.engine,
        progress: harness.progress,
        pip: harness.pip,
      );
      await controller.load();
      await tester.pump();
      gateway.gate = Completer<void>();
      final switching = controller.useTorrent(torrentChoice());
      await tester.pump();
      expect(controller.notice.value, 'Menyiapkan torrent…');
      await tester.pump(const Duration(seconds: 1));
      expect(controller.notice.value, contains('12 peer'));
      gateway.gate!.complete();
      await switching;
      await tester.pump();
      expect(controller.notice.value, isNull);
      expect(controller.loaded!.playback.source, torrentSource);
      expect(harness.engine.opened.last.url, 'http://127.0.0.1:4000/ep.mkv');
      expect(
        await harness.loader.refresh(controller.loaded!),
        same(controller.loaded!.stream),
      );
      controller.dispose();
      await tester.pump();
      expect(gateway.stops, 1);
    },
  );

  WatchController controllerOf(WatchHarness harness) => WatchController(
    request: WatchRequest(
      reference: reference,
      kind: MediaKindDto.anime,
      title: 'Judul',
      episode: 1,
    ),
    loader: harness.loader,
    engineFactory: () => harness.engine,
    progress: harness.progress,
    pip: harness.pip,
  );

  testWidgets('closing the player while the torrent prepares stops it', (
    tester,
  ) async {
    final controller = controllerOf(WatchHarness());
    await controller.load();
    await tester.pump();
    gateway.gate = Completer<void>();
    final switching = controller.useTorrent(torrentChoice());
    await tester.pump();
    controller.dispose();
    await tester.pump(const Duration(seconds: 1));
    expect(gateway.stops, 1);
    gateway.gate!.complete();
    await switching;
    expect(gateway.stops, 1);
  });

  testWidgets('moving to another torrent does not stop the new one', (
    tester,
  ) async {
    final controller = controllerOf(WatchHarness());
    await controller.load();
    await tester.pump();
    await controller.useTorrent(torrentChoice(hash: 'first'));
    await tester.pump();
    await controller.useTorrent(torrentChoice(hash: 'second'));
    await tester.pump();
    expect(gateway.stops, 0);
    expect(controller.loaded!.playback.source, torrentSource);
    controller.dispose();
    await tester.pump();
    expect(gateway.stops, 1);
  });

  test('a torrent knows its episode even before the list loads', () {
    const known = UnitDto(id: 'u3', number: 3, label: 'Pulang');
    expect(torrentUnit([known], 3), same(known));
    expect(torrentUnit(const [], 4).label, 'Episode 4');
    expect(torrentUnit(const [], 12.5).label, 'Episode 12.5');
  });

  testWidgets('a torrent still plays when no ordinary server opened', (
    tester,
  ) async {
    final harness = WatchHarness(failToLoad: true);
    final controller = controllerOf(harness);
    await controller.load();
    await tester.pump();
    expect(controller.loaded, isNull);
    await controller.useTorrent(torrentChoice());
    await tester.pump();
    expect(controller.error, isNull);
    expect(controller.loaded!.playback.source, torrentSource);
    expect(controller.loaded!.playback.unit.number, 1);
    controller.dispose();
    await tester.pump();
  });

  testWidgets(
    'the server sheet offers torrents when no ordinary server opened',
    (tester) async {
      final harness = WatchHarness(failToLoad: true);
      await harness.open(tester);
      await tester.tap(find.byKey(const Key('change-server')));
      await tester.pumpAndSettle();
      expect(find.text('Ganti server'), findsWidgets);
      expect(find.byKey(const Key('torrent-option-abc')), findsOneWidget);
    },
  );
}
