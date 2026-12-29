import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/watch/player/own_controls_view.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/subtitle_overlay.dart';

import '../../support/screen_harness.dart';
import 'fake_engine.dart';
import 'watch_fixtures.dart';

class _Engine extends FakeEngine implements OwnControlsEngine {
  @override
  Stream<void> get fullscreenAsks => const Stream.empty();
}

void main() {
  late _Engine engine;
  late PlayerSession session;

  Future<void> open(WidgetTester tester) async {
    engine = _Engine();
    session = PlayerSession(
      engine: engine,
      stream: streamOf('film'),
      refetch: () async => streamOf('film'),
    );
    await session.start(Duration.zero);
    await ScreenHarness().pump(
      tester,
      OwnControlsView(
        session: session,
        engine: engine,
        settings: defaultSettings,
        onFullscreen: () {},
      ),
    );
  }

  bool lifted(WidgetTester tester) =>
      tester.widget<SubtitleOverlay>(find.byType(SubtitleOverlay)).lifted;

  testWidgets('subtitles make room while the controls are up', (tester) async {
    await open(tester);
    expect(lifted(tester), isFalse);
    await tester.tapAt(const Offset(200, 200));
    await tester.pump();
    expect(lifted(tester), isTrue);
    await tester.pump(controlsLinger);
    expect(lifted(tester), isFalse);
    engine.emit(playing: false);
    await tester.pump();
    expect(lifted(tester), isTrue);
    await session.close();
  });

  testWidgets('a failure offers another try', (tester) async {
    await open(tester);
    session.failure.value = 'Tidak bisa diputar';
    await tester.pump();
    expect(find.text('Coba lagi'), findsOneWidget);
    await session.close();
  });
}
