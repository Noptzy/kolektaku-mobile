import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_engine.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';

import 'embed_stage.dart';

void main() {
  testWidgets('waits as buffering until the page plays', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester, start: 30);
    expect(find.byKey(const Key('surface')), findsOneWidget);
    expect(stage.scripts, ['window.embed.open(30)']);
    expect(stage.now.buffering, isTrue);
    expect(stage.now.position, const Duration(seconds: 30));
    stage.say(EmbedSignal.play, 30);
    expect(stage.now.playing, isTrue);
    expect(stage.now.buffering, isFalse);
    expect(stage.now.duration, const Duration(seconds: 100));
    await stage.engine.dispose();
  });

  testWidgets('a seek shows its target until the page has moved', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.play);
    await stage.engine.seekTo(const Duration(seconds: 60));
    expect(stage.scripts.last, 'window.embed.seek(60.0)');
    stage.say(EmbedSignal.time, 2);
    expect(stage.now.position, const Duration(seconds: 60));
    expect(stage.now.buffering, isTrue);
    stage.say(EmbedSignal.seeked, 60);
    expect(stage.now.buffering, isFalse);
    await stage.engine.dispose();
  });

  testWidgets('pausing and ending stop the clock', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.play);
    await stage.engine.pause();
    expect(stage.scripts.last, 'window.embed.pause()');
    stage.say(EmbedSignal.pause, 5);
    expect(stage.now.playing, isFalse);
    await stage.engine.play();
    expect(stage.scripts.last, 'window.embed.play()');
    stage.say(EmbedSignal.ended, 99);
    expect(stage.now.position, stage.now.duration);
    await stage.engine.dispose();
  });

  testWidgets('moving time counts as playing without a play signal', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester, start: 118);
    stage.say(EmbedSignal.seeked, 118);
    stage.say(EmbedSignal.time, 118);
    expect(stage.now.buffering, isTrue);
    stage.say(EmbedSignal.time, 119);
    expect(stage.now.playing, isTrue);
    expect(stage.now.buffering, isFalse);
    await tester.pump(const Duration(seconds: 20));
    stage.say(EmbedSignal.time, 139);
    await tester.pump(const Duration(seconds: 10));
    expect(stage.now.failure, isNull);
    await stage.engine.dispose();
  });

  testWidgets('a late time or a jump does not undo a pause', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.play);
    stage.say(EmbedSignal.time, 5);
    await stage.engine.pause();
    stage.say(EmbedSignal.pause, 5);
    stage.say(EmbedSignal.time, 6);
    expect(stage.now.playing, isFalse);
    await stage.engine.play();
    stage.say(EmbedSignal.time, 60);
    expect(stage.now.playing, isFalse);
    stage.say(EmbedSignal.time, 61);
    expect(stage.now.playing, isTrue);
    await stage.engine.dispose();
  });

  testWidgets('says so when nothing plays in time', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    await tester.pump(const Duration(seconds: 26));
    expect(stage.now.failure, embedFailure);
    await stage.engine.dispose();
  });

  testWidgets('fails on an error, a lost page and an unknown address', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.error);
    expect(stage.now.failure, embedFailure);
    await stage.open(tester);
    expect(stage.now.failure, isNull);
    stage.link.onBroken();
    expect(stage.now.failure, embedFailure);
    await stage.engine.open(const PlayableSource(url: 'film:2'));
    expect(stage.now.failure, embedFailure);
    await stage.engine.dispose();
  });

  testWidgets('opening again shows a fresh page and drops the old one', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    final old = stage.link;
    await stage.open(tester, start: 40);
    expect(stage.link, isNot(old));
    old.onEvent(const EmbedEvent(EmbedSignal.play));
    old.onBroken();
    expect(stage.now.playing, isFalse);
    expect(stage.now.failure, isNull);
    await stage.engine.dispose();
  });

  testWidgets('a chosen speed reaches the page once it plays', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    await stage.engine.setSpeed(1.5);
    expect(stage.scripts, hasLength(1));
    stage.say(EmbedSignal.play);
    await tester.pump();
    expect(stage.scripts.last, 'window.embed.speed(1.5)');
    expect(stage.now.speed, 1.5);
    await stage.engine.setSpeed(1);
    expect(stage.scripts.last, 'window.embed.speed(1.0)');
    await stage.engine.dispose();
  });

  testWidgets('offers the heights the page reports and drops them again', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    expect(await stage.engine.qualities(), isEmpty);
    stage.link.onEvent(
      const EmbedEvent(EmbedSignal.qualities, heights: [480, 2160, 1080]),
    );
    expect(stage.engine.liveQualities.value.map((one) => one.label), [
      '4K',
      '1080p',
      '480p',
    ]);
    await stage.engine.selectQuality('1080');
    expect(stage.scripts.last, 'window.embed.quality(1080)');
    await stage.engine.selectQuality(null);
    expect(stage.scripts.last, 'window.embed.quality(null)');
    await stage.engine.open(embedSource);
    expect(stage.engine.liveQualities.value, isEmpty);
    await stage.engine.dispose();
  });

  testWidgets('has no list of qualities before the page tells', (tester) async {
    final stage = EmbedStage();
    await stage.engine.selectQuality('720');
    expect(await stage.engine.qualities(), isEmpty);
    await stage.engine.dispose();
  });
}
