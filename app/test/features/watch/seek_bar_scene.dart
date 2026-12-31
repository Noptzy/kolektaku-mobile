import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/player/seek_bar.dart';
import 'package:kolektaku/features/watch/player/seek_painter.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import '../../support/screen_harness.dart';

SkipDto skip(String kind, int start, int end) =>
    SkipDto(kind: kind, startMs: BigInt.from(start), endMs: BigInt.from(end));

const length = Duration(minutes: 20);

Future<(List<double>, ValueNotifier<List<SkipDto>>)> show(
  WidgetTester tester, {
  List<SkipDto> skips = const [],
  Duration position = Duration.zero,
}) async {
  final seeks = <double>[];
  final marks = ValueNotifier<List<SkipDto>>(skips);
  addTearDown(marks.dispose);
  final snapshot = ValueNotifier(
    PlaybackSnapshot(position: position, duration: length),
  );
  addTearDown(snapshot.dispose);
  await ScreenHarness().pump(
    tester,
    Center(
      child: SizedBox(
        width: 300,
        child: SeekBar(snapshot: snapshot, onSeek: seeks.add, skips: marks),
      ),
    ),
  );
  return (seeks, marks);
}

Future<void> showState(
  WidgetTester tester,
  ValueNotifier<PlaybackSnapshot> snapshot, {
  ValueNotifier<bool>? waiting,
}) {
  addTearDown(snapshot.dispose);
  return ScreenHarness().pump(
    tester,
    Center(
      child: SizedBox(
        width: 300,
        child: SeekBar(snapshot: snapshot, waiting: waiting, onSeek: (_) {}),
      ),
    ),
  );
}

SeekPainter painter(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(
    find.descendant(
      of: find.byKey(const Key('seek-bar')),
      matching: find.byType(CustomPaint),
    ),
  );
  return paint.painter! as SeekPainter;
}
