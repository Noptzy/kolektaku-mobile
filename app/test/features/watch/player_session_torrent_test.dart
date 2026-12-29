import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/platform/stream_resolver.dart';
import 'package:kolektaku/src/rust/dto/stream.dart';

import 'fake_engine.dart';

ResolvedStream local() => ResolvedStream(
  set: const StreamSetDto(
    sources: [
      StreamSourceDto(
        url: 'http://127.0.0.1:1/a.mkv',
        kind: 'file',
        quality: 1080,
        label: 'Torrent',
        isDefault: true,
      ),
    ],
    headers: [],
    subtitles: [],
    skips: [],
  ),
  headers: const {},
);

void main() {
  testWidgets('a torrent keeps waiting for data instead of giving up', (
    tester,
  ) async {
    final engine = FakeEngine();
    var released = 0;
    final session = PlayerSession(
      engine: engine,
      stream: local(),
      refetch: () async => local(),
      plan: RetryPlan.torrent,
      release: () async => released++,
    );
    await session.start(Duration.zero);
    for (var stall = 0; stall < 3; stall++) {
      engine.emit(failure: 'Source error');
      await tester.pump();
      expect(session.waiting.value, isTrue);
      await tester.pump(retryWait);
      await tester.pump();
      expect(session.waiting.value, isFalse);
      expect(session.failure.value, isNull);
    }
    expect(engine.opened.length, 4);
    await session.close();
    expect(released, 1);
  });

  testWidgets('an ordinary stream still gives up after one fresh try', (
    tester,
  ) async {
    final engine = FakeEngine();
    final session = PlayerSession(
      engine: engine,
      stream: local(),
      refetch: () async => local(),
    );
    await session.start(Duration.zero);
    engine.emit(failure: 'Source error');
    await tester.pump();
    engine.emit(failure: 'Source error');
    await tester.pump();
    expect(session.failure.value, 'Source error');
    await session.close();
  });
}
