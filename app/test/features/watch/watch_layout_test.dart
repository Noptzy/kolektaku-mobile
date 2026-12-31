import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/watch_player_view.dart';

import 'watch_harness.dart';

const _panel = Key('watch-panel');

Object _session(WidgetTester tester) =>
    tester.widget<WatchPlayerView>(find.byType(WatchPlayerView)).session;

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size * 2;
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('changing the window keeps the same player running', (
    tester,
  ) async {
    final harness = WatchHarness();
    await harness.open(tester, size: const Size(390, 844));
    final session = _session(tester);
    final screens = [
      const Size(1000, 800),
      const Size(1440, 900),
      const Size(844, 390),
      const Size(390, 844),
    ];
    for (final size in screens) {
      await _resize(tester, size);
      expect(_session(tester), same(session), reason: '$size');
    }
    await tester.tap(find.byKey(const Key('fullscreen')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_session(tester), same(session));
    expect(harness.engine.opened, hasLength(1));
    expect(harness.engine.disposed, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wide window has its own panel of 420', (tester) async {
    await WatchHarness().open(tester, size: const Size(1440, 900));
    final panel = tester.getRect(find.byKey(_panel));
    expect(panel.width, 420);
    expect(panel.right, 1440 - 16);
    expect(
      find.descendant(
        of: find.byKey(_panel),
        matching: find.text('12 episode'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a narrower window puts the episodes on the page', (
    tester,
  ) async {
    await WatchHarness().open(tester, size: const Size(1000, 900));
    expect(find.byKey(_panel), findsNothing);
  });

  testWidgets('on a phone the video stays on top while the page scrolls', (
    tester,
  ) async {
    await WatchHarness().open(tester, size: const Size(390, 844));
    final before = tester.getRect(find.byType(WatchPlayerView));
    expect(before.width / before.height, closeTo(16 / 9, 0.01));
    await tester.drag(
      find.byKey(const Key('watch-page')),
      const Offset(0, -300),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.getRect(find.byType(WatchPlayerView)), before);
  });
}
