import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'embed_stage.dart';

void main() {
  testWidgets('a chosen light is sent, and again once the page plays', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.engine.setLight(PictureLightDto.brighter);
    await tester.pump();
    expect(stage.scripts.last, 'window.embed.light?.("brighter")');
    stage.scripts.clear();
    stage.say(EmbedSignal.play);
    await tester.pump();
    expect(stage.scripts, contains('window.embed.light?.("brighter")'));
    stage.engine.setLight(PictureLightDto.auto);
    await tester.pump();
    expect(stage.scripts.last, 'window.embed.light?.("auto")');
    await stage.engine.dispose();
  });

  testWidgets('the automatic light needs no word to the page', (tester) async {
    final stage = EmbedStage();
    await stage.open(tester);
    stage.say(EmbedSignal.play);
    await tester.pump();
    expect(stage.scripts.where((one) => one.contains('light')), isEmpty);
    await stage.engine.dispose();
  });

  testWidgets('a deep colour video is known until another one opens', (
    tester,
  ) async {
    final stage = EmbedStage();
    await stage.open(tester);
    expect(stage.engine.deepColor.value, isFalse);
    stage.say(EmbedSignal.deep);
    expect(stage.engine.deepColor.value, isTrue);
    await stage.engine.open(embedSource);
    expect(stage.engine.deepColor.value, isFalse);
    await stage.engine.dispose();
  });
}
