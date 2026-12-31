import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_engine.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_link.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';

const embedPage = (
  html: '<html></html>',
  allowedHosts: ['player.test'],
  frameScript: '',
);
const embedSource = PlayableSource(url: 'film:1');

class EmbedStage {
  EmbedStage({SpokenLanguage? spoken}) {
    engine = EmbedPlaybackEngine(
      spoken: spoken,
      pageOf: (url) => url == 'film:1' ? embedPage : null,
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
    await engine.open(embedSource, start: Duration(seconds: start));
    await tester.pump();
  }
}
