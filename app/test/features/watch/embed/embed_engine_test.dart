import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_engine.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_link.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';

const _page = (html: '<html></html>', allowedHost: 'player.test');
const _source = PlayableSource(url: 'film:1');

class _Stage {
  _Stage() {
    engine = EmbedPlaybackEngine(
      pageOf: (url) => url == 'film:1' ? _page : null,
      surface: (page, link) {
        this.link = link..attach((script) async => scripts.add(script));
        return const SizedBox(key: Key('surface'));
      },
    );
  }

  late final EmbedPlaybackEngine engine;
  late EmbedLink link;
  final List<String> scripts = [];

  PlaybackSnapshot get now => engine.snapshot.value;

  void say(EmbedSignal signal, [int at = 0, int length = 100]) => link.onEvent(
    EmbedEvent(
      signal,
      at: Duration(seconds: at),
      length: Duration(seconds: length),
    ),
  );

  Future<void> open(WidgetTester tester, {int start = 0}) async {
    await tester.pumpWidget(
      Directionality(textDirection: TextDirection.ltr, child: engine.view),
    );
    await engine.open(_source, start: Duration(seconds: start));
    await tester.pump();
  }
}

void main() {
  testWidgets('waits as buffering until the page plays', (tester) async {
    final stage = _Stage();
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
    final stage = _Stage();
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
    final stage = _Stage();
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

  testWidgets('says so when nothing plays in time', (tester) async {
    final stage = _Stage();
    await stage.open(tester);
    await tester.pump(const Duration(seconds: 31));
    expect(stage.now.failure, embedFailure);
    await stage.engine.dispose();
  });

  testWidgets('fails on an error, a lost page and an unknown address', (
    tester,
  ) async {
    final stage = _Stage();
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
    final stage = _Stage();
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

  testWidgets('passes on the wish to fill the screen', (tester) async {
    final stage = _Stage();
    await stage.open(tester);
    var asked = 0;
    stage.engine.fullscreenAsks.listen((_) => asked++);
    stage.say(EmbedSignal.fullscreen);
    await tester.pump();
    expect(asked, 1);
    expect(stage.now.failure, isNull);
    await stage.engine.dispose();
  });

  testWidgets('has one speed and no list of qualities', (tester) async {
    final stage = _Stage();
    expect(stage.engine, isA<OwnControlsEngine>());
    await stage.engine.setSpeed(2);
    await stage.engine.selectQuality('720');
    expect(await stage.engine.qualities(), isEmpty);
    await stage.engine.dispose();
  });
}
