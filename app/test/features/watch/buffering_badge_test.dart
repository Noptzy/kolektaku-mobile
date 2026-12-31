import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/watch_player_view.dart';
import 'package:flutter/widgets.dart';
import 'package:kolektaku/widgets/cat_loader.dart';

import '../../widgets/widget_harness.dart';
import 'fake_engine.dart';
import 'player_extras_ui_support.dart';

void main() {
  testWidgets('the cat keeps turning above the retry notice', (tester) async {
    final engine = FakeEngine();
    final session = PlayerSession(
      engine: engine,
      stream: stream(),
      refetch: () async => stream(),
      plan: RetryPlan.patient,
    );
    final notice = ValueNotifier<String?>(null);
    addTearDown(notice.dispose);
    await session.start(Duration.zero);
    await pumpAtSize(
      tester,
      Center(
        child: SizedBox(
          width: 760,
          height: 360 * 9 / 16,
          child: Stack(
            children: [
              WatchPlayerView(
                session: session,
                title: 'Judul',
                fullscreen: false,
                controlsVisible: true,
                onToggleControls: () {},
                onInteract: () {},
                onFullscreen: () {},
                onBack: () {},
                notice: notice,
              ),
            ],
          ),
        ),
      ),
    );
    engine.emitBuffering();
    await tester.pump();
    expect(find.byType(CatLoader), findsOneWidget);
    expect(find.byKey(const Key('player-note-text')), findsNothing);
    engine.emit(failure: 'putus');
    await tester.pump();
    engine.emitBuffering();
    await tester.pump();
    expect(find.text(tryingNotice), findsOneWidget);
    final shown = tester.getRect(find.byKey(const Key('player-note-text')));
    final cat = tester.getRect(find.byType(CatLoader));
    expect(shown.top, greaterThanOrEqualTo(cat.bottom));
    expect(find.byKey(const Key('play-pause')), findsNothing);
    await session.close();
    await tester.pump(const Duration(seconds: 5));
  });
}
