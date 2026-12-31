import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'watch_harness.dart';

Future<WatchHarness> _open(WidgetTester tester) async {
  final harness = WatchHarness(episode: 5);
  await harness.open(tester);
  harness.engine.emit(position: const Duration(minutes: 1), playing: true);
  harness.engine.log.clear();
  await tester.pump();
  return harness;
}

void main() {
  testWidgets('space and K pause and play', (tester) async {
    final harness = await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.space);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    expect(harness.engine.log, ['pause', 'play']);
  });

  testWidgets('arrows skip five seconds, J and L ten', (tester) async {
    final harness = await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyJ);
    expect(harness.engine.log, ['seek 65', 'seek 60', 'seek 70', 'seek 60']);
  });

  testWidgets('F enters fullscreen and Escape leaves it', (tester) async {
    final harness = await _open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.fullscreen.log, ['enter']);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.fullscreen.log, ['enter', 'exit']);
  });

  testWidgets('shift with N or P changes the episode', (tester) async {
    final harness = await _open(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyN);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.openedEpisodes, [5, 6]);
  });

  testWidgets('shortcuts of the system are left alone', (tester) async {
    final harness = await _open(tester);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyL);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(harness.engine.log, isEmpty);
    expect(harness.fullscreen.log, isEmpty);
  });

  testWidgets('a mouse click pauses and a second click fills the screen', (
    tester,
  ) async {
    final harness = await _open(tester);
    final spot = spotOn(tester, 'zone-forward');
    await tester.tapAt(spot, kind: PointerDeviceKind.mouse);
    expect(harness.engine.log, ['pause']);
    await tester.tapAt(spot, kind: PointerDeviceKind.mouse);
    await tester.pump(const Duration(milliseconds: 300));
    expect(harness.engine.log, ['pause', 'play']);
    expect(harness.fullscreen.log, ['enter']);
  });
}
