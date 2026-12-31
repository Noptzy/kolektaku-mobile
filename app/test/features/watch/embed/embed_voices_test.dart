import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/menu/menu_item.dart';
import 'package:kolektaku/features/watch/player/spoken_language.dart';
import 'package:kolektaku/features/watch/player/voice_page.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'embed_stage.dart';

const _heard = [
  (language: 'en', on: true),
  (language: 'ja', on: false),
  (language: 'it', on: false),
];

Future<EmbedStage> _open(WidgetTester tester, String? original) async {
  final stage = EmbedStage(
    spoken: SpokenLanguage(original: () async => original),
  );
  await stage.open(tester);
  stage.scripts.clear();
  return stage;
}

Future<void> _hear(WidgetTester tester, EmbedStage stage) async {
  stage.link.onEvent(const EmbedEvent(EmbedSignal.voices, voices: _heard));
  await tester.pump();
}

void main() {
  test('voices are read from the message of the page', () {
    final event = embedEventOf([
      'voices',
      [
        {'language': 'en', 'on': true},
        {'language': 'ja-JP', 'on': false},
        {'on': true},
        'rusak',
      ],
    ]);
    expect(event!.voices, _heard.take(2));
  });

  testWidgets('a film is heard in the language it was made in', (tester) async {
    final stage = await _open(tester, 'ja');
    await _hear(tester, stage);
    expect(stage.scripts, ['window.embed.voice?.("ja")']);
    expect(voiceNow(stage.engine), 'Jepang');
    await stage.engine.dispose();
  });

  testWidgets('without that language the voice is left alone', (tester) async {
    final stage = await _open(tester, 'ko');
    await _hear(tester, stage);
    expect(stage.scripts, isEmpty);
    expect(voiceNow(stage.engine), 'Inggris');
    await stage.engine.dispose();
  });

  testWidgets('a picked voice stays on when the page tells its list again', (
    tester,
  ) async {
    final stage = await _open(tester, 'ja');
    await _hear(tester, stage);
    stage.engine.pickVoice('it');
    await tester.pump();
    expect(stage.scripts.last, 'window.embed.voice?.("it")');
    expect(voiceNow(stage.engine), 'Italia');
    await _hear(tester, stage);
    expect(stage.scripts.last, 'window.embed.voice?.("it")');
    expect(voiceNow(stage.engine), 'Italia');
    await stage.engine.dispose();
  });

  testWidgets('the menu names each language and marks the one heard', (
    tester,
  ) async {
    final stage = await _open(tester, 'ja');
    await _hear(tester, stage);
    var closed = 0;
    await tester.pumpWidget(
      ShadApp(
        home: VoicePage(voices: stage.engine, onPicked: () => closed++),
      ),
    );
    final marked = tester
        .widgetList<PlayerMenuItem>(find.byType(PlayerMenuItem))
        .map((item) => (item.label, item.selected));
    expect(marked, [('Inggris', false), ('Jepang', true), ('Italia', false)]);
    await tester.tap(find.text('Inggris'));
    expect(voiceNow(stage.engine), 'Inggris');
    expect(closed, 1);
    await stage.engine.dispose();
  });

  test('a failing lookup and an old language code are handled', () async {
    final failing = SpokenLanguage(original: () => Future.error('putus'));
    expect(await failing.wanted(_heard), isNull);
    final cantonese = SpokenLanguage(original: () async => 'cn');
    expect(await cantonese.wanted([(language: 'zh', on: false)]), 'zh');
  });
}
