import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/player_overlays.dart';
import 'package:kolektaku/features/watch/player/player_session.dart';
import 'package:kolektaku/features/watch/player/watch_player_view.dart';
import 'package:kolektaku/features/watch/torrent_notice.dart';
import 'package:flutter/widgets.dart';

import '../../widgets/widget_harness.dart';
import 'fake_engine.dart';
import 'player_extras_ui_support.dart';

void main() {
  testWidgets('the retry notice takes the place of the loading badge', (
    tester,
  ) async {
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
      Stack(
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
          ),
          TorrentNotice(notice: notice, session: session),
        ],
      ),
    );
    engine.emitBuffering();
    await tester.pump();
    expect(find.byType(BufferingBadge), findsOneWidget);
    engine.emit(failure: 'putus');
    await tester.pump();
    engine.emitBuffering();
    await tester.pump();
    expect(find.text(tryingNotice), findsOneWidget);
    expect(find.byType(BufferingBadge), findsNothing);
    await session.close();
    await tester.pump(const Duration(seconds: 5));
  });
}
