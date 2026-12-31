import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/ttl_cache.dart';
import 'package:kolektaku/features/watch/episode_loader.dart';
import 'package:kolektaku/features/watch/player/retry_plan.dart';
import 'package:kolektaku/features/watch/quick/quick_episode_loader.dart';
import 'package:kolektaku/features/watch/quick/quick_source.dart';
import 'package:kolektaku/features/watch/watch_controller.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/embed.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../detail/detail_support.dart' show units;
import '../fake_engine.dart';
import '../watch_fixtures.dart';
import '../watch_harness.dart';

class _Rig {
  final harness = WatchHarness();
  final engine = FakeEngine();
  final asked = <(double, bool)>[];
  bool wanted = true;
  bool english = false;
  Object? problem;

  late final loader = QuickEpisodeLoader(
    rest: harness.loader,
    wanted: () => wanted,
    dubbed: () => english,
    counted: () async => units(3, source: quickSource).units,
    engine: (_) => engine,
    troubled: TtlCache(lifetime: const Duration(minutes: 1)),
    open: ({required reference, required episode, required dubbed}) async {
      asked.add((episode, dubbed));
      final error = problem;
      if (error != null) throw error;
      return const EmbedPlaybackDto(
        html: '',
        allowedHosts: ['a.test'],
        frameScript: '',
        subtitles: [],
      );
    },
  );

  Future<LoadedEpisode> load({
    double episode = 1,
    String? preferred,
    List<String> exclude = const [],
  }) => loader.load(reference, episode, preferred: preferred, exclude: exclude);
}

void main() {
  test('the quick source opens first, without matching any other', () async {
    final rig = _Rig();
    final loaded = await rig.load();
    expect(loaded.playback.source, quickSource);
    expect(loaded.retry, RetryPlan.brief);
    expect(rig.harness.loads, 0);
    final dub = await rig.loader.useServer(loaded, 'dub');
    await rig.loader.refresh(dub);
    expect(rig.asked, [(1, false), (1, true), (1, true)]);
    expect(await rig.loader.unitsOrEmpty(reference), hasLength(3));
  });

  test('the voice chosen in the settings comes first', () async {
    final rig = _Rig()..english = true;
    final loaded = await rig.load();
    expect(rig.asked, [(1, true)]);
    expect(loaded.serverId, 'dub');
  });

  test('a chosen source, a half episode and a refusal go around it', () async {
    final rig = _Rig();
    expect((await rig.load(preferred: 'b')).playback.source, 'b');
    expect((await rig.load(episode: 1.5)).playback.source, 'a');
    rig.wanted = false;
    expect((await rig.load()).playback.source, 'a');
    expect(rig.asked, isEmpty);
    final asked = await rig.load(preferred: quickSource);
    expect(asked.playback.source, quickSource);
  });

  test('after trouble the other sources stay in charge', () async {
    final rig = _Rig();
    final next = await rig.load(exclude: [quickSource]);
    expect(next.playback.source, 'a');
    expect(next.switchedFrom, quickSource);
    expect((await rig.load(episode: 2)).playback.source, 'a');
    expect(rig.asked, isEmpty);
  });

  test('a source that is switched off is passed over silently', () async {
    final rig = _Rig()..problem = StateError('off');
    final loaded = await rig.load();
    expect(loaded.playback.source, 'a');
    expect(loaded.switchedFrom, isNull);
  });

  testWidgets('a quick source that never plays hands over by itself', (
    tester,
  ) async {
    final rig = _Rig();
    final controller = WatchController(
      request: WatchRequest(
        reference: reference,
        kind: MediaKindDto.anime,
        title: 'Judul',
        episode: 1,
        startAt: const Duration(seconds: 90),
      ),
      loader: rig.loader,
      engineFactory: () => rig.harness.engine,
      progress: rig.harness.progress,
      pip: rig.harness.pip,
    );
    await controller.load();
    expect(controller.loaded!.playback.source, quickSource);
    rig.engine.emit(failure: 'tidak ada gambar');
    await tester.pump();
    await tester.pump();
    expect(controller.loaded!.playback.source, 'a');
    expect(controller.loaded!.switchedFrom, quickSource);
    expect(rig.harness.engine.startedAt.single, const Duration(seconds: 90));
    controller.dispose();
    await tester.pump(const Duration(seconds: 1));
  });
}
