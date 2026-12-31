import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/platform/steady_signal.dart';

const _patience = Duration(milliseconds: 60);

Future<void> _wait(int millis) =>
    Future<void>.delayed(Duration(milliseconds: millis));

void main() {
  late StreamController<bool> source;
  late List<bool> heard;
  late StreamSubscription<bool> watching;

  setUp(() {
    source = StreamController<bool>();
    heard = [];
    watching = steadySignal(
      source.stream,
      patience: _patience,
    ).listen(heard.add);
  });

  tearDown(() => watching.cancel());

  test('a short dip is never reported', () async {
    source.add(true);
    source.add(false);
    await _wait(10);
    source.add(true);
    await _wait(150);
    expect(heard, [true, true]);
  });

  test('a lasting loss is reported once until the net is back', () async {
    source.add(false);
    await _wait(10);
    source.add(false);
    await _wait(150);
    expect(heard, [false]);
    source.add(true);
    await _wait(10);
    expect(heard, [false, true]);
  });
}
