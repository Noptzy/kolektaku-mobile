import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_engine.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';

import 'embed_stage.dart';

void main() {
  testWidgets('a page that is ready but never plays fails early', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester, start: 123);
    await tester.pump(const Duration(seconds: 2));
    stage.say(EmbedSignal.ready, 0, 0);
    await tester.pump(const Duration(seconds: 7));
    expect(stage.now.failure, isNull);
    await tester.pump(const Duration(seconds: 2));
    expect(stage.now.failure, embedFailure);
    expect(stage.now.position, const Duration(seconds: 123));
    await stage.engine.dispose();
  });

  testWidgets('a page that plays after being ready is left alone', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.ready, 0, 0);
    await tester.pump(const Duration(seconds: 6));
    stage.say(EmbedSignal.play);
    await tester.pump(const Duration(seconds: 10));
    expect(stage.now.failure, isNull);
    await stage.engine.dispose();
  });

  testWidgets('a jump while paused never loads forever', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.play);
    stage.say(EmbedSignal.pause, 5);
    await stage.engine.seekTo(const Duration(seconds: 60));
    expect(stage.now.buffering, isTrue);
    await tester.pump(const Duration(seconds: 9));
    expect(stage.now.buffering, isFalse);
    expect(stage.now.failure, isNull);
    expect(stage.now.position, const Duration(seconds: 60));
    await stage.engine.dispose();
  });
}
