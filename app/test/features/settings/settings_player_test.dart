import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'settings_support.dart';

void main() {
  testWidgets('a starting quality is saved', (tester) async {
    final harness = await openPage(tester, 'pemutar');
    await choose(tester, SettingId.quality, '720p');
    expect(harness.settings.saves.single.quality, QualityDto.p720);
  });

  testWidgets('a brighter picture for dark films is saved', (tester) async {
    final harness = await openPage(tester, 'menonton');
    await choose(tester, SettingId.pictureLight, 'Lebih terang');
    expect(
      harness.settings.saves.single.pictureLight,
      PictureLightDto.brighter,
    );
  });

  testWidgets('the voice is Japanese until another one is chosen', (
    tester,
  ) async {
    final harness = await openPage(tester, 'menonton');
    expect(
      chosen<VoiceLanguageDto>(tester, SettingId.voice),
      VoiceLanguageDto.japanese,
    );
    await choose(tester, SettingId.voice, 'Inggris');
    expect(harness.settings.saves.single.voice, VoiceLanguageDto.english);
  });

  testWidgets('the two switches change auto-next and auto-skip', (
    tester,
  ) async {
    final harness = await openPage(tester, 'pemutar');
    await openRow(tester, SettingId.autoNext);
    expect(harness.settings.saves.last.autoNext, isFalse);
    await openRow(tester, SettingId.autoSkip);
    expect(harness.settings.saves.last.autoSkip, isTrue);
  });

  testWidgets('the page has its name and a back button', (tester) async {
    await openPage(tester, 'pemutar');
    expect(find.text('Menonton'), findsOneWidget);
    expect(find.byKey(const Key('settings-back')), findsOneWidget);
  });
}
