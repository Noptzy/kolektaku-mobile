import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/seek_bar.dart';

import 'seek_bar_scene.dart';

void main() {
  group('SeekBar', () {
    testWidgets('paints the intro and outro in their own colour', (
      tester,
    ) async {
      await show(
        tester,
        skips: [skip('intro', 60000, 120000), skip('outro', 1080000, 1190000)],
      );
      expect(painter(tester).marks, hasLength(2));
      expect(painter(tester).markColor, skipMarkColor);
      expect(painter(tester).markColor, isNot(painter(tester).playedColor));
    });

    testWidgets('has no marks when the episode has none', (tester) async {
      await show(tester);
      expect(painter(tester).marks, isEmpty);
    });

    testWidgets('marks appear when the stream brings them', (tester) async {
      final (_, marks) = await show(tester);
      marks.value = [skip('intro', 0, 90000)];
      await tester.pump();
      expect(painter(tester).marks, hasLength(1));
    });

    testWidgets('follows the playback position', (tester) async {
      await show(tester, position: const Duration(minutes: 10));
      expect(painter(tester).fraction, closeTo(0.5, 1e-9));
    });

    testWidgets('the line is straight while the video plays', (tester) async {
      await showState(
        tester,
        ValueNotifier(const PlaybackSnapshot(duration: length, playing: true)),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(painter(tester).wave.value, 0);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the line waves only until the video is loaded', (
      tester,
    ) async {
      final snapshot = ValueNotifier(const PlaybackSnapshot());
      await showState(tester, snapshot);
      snapshot.value = const PlaybackSnapshot(
        duration: length,
        buffering: true,
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(painter(tester).wave.value, 1);
      final waving = painter(tester).flow.value;
      await tester.pump(const Duration(milliseconds: 200));
      expect(painter(tester).flow.value, isNot(waving));
      snapshot.value = const PlaybackSnapshot(duration: length, playing: true);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(painter(tester).wave.value, 0);
      final rested = painter(tester).flow.value;
      await tester.pump(const Duration(milliseconds: 200));
      expect(painter(tester).flow.value, rested);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the line waves while the stream is opened again', (
      tester,
    ) async {
      final waiting = ValueNotifier(false);
      addTearDown(waiting.dispose);
      await showState(
        tester,
        ValueNotifier(const PlaybackSnapshot(duration: length)),
        waiting: waiting,
      );
      expect(painter(tester).wave.value, 0);
      waiting.value = true;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(painter(tester).wave.value, 1);
      waiting.value = false;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(painter(tester).wave.value, 0);
    });

    testWidgets('a tap seeks to that place', (tester) async {
      final (seeks, _) = await show(tester);
      final box = tester.getRect(find.byKey(const Key('seek-bar')));
      await tester.tapAt(Offset(box.left + 150, box.center.dy));
      expect(seeks.single, closeTo(0.5, 0.01));
    });

    testWidgets('a drag seeks once when the finger lifts', (tester) async {
      final (seeks, _) = await show(tester);
      final box = tester.getRect(find.byKey(const Key('seek-bar')));
      final gesture = await tester.startGesture(
        Offset(box.left, box.center.dy),
      );
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      expect(seeks, isEmpty);
      expect(painter(tester).dragging, isTrue);
      await gesture.moveBy(const Offset(100, 0));
      await gesture.up();
      await tester.pump();
      expect(seeks, hasLength(1));
      expect(seeks.single, closeTo(0.67, 0.05));
      expect(painter(tester).dragging, isFalse);
    });

    testWidgets('dragging past the ends stays inside the video', (
      tester,
    ) async {
      final (seeks, _) = await show(tester);
      final box = tester.getRect(find.byKey(const Key('seek-bar')));
      final gesture = await tester.startGesture(
        Offset(box.left + 50, box.center.dy),
      );
      await gesture.moveBy(const Offset(-500, 0));
      await gesture.up();
      await tester.pump();
      expect(seeks.single, 0);
    });
  });
}
