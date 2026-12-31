import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/translation_labels.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

Future<ScreenHarness> open(
  WidgetTester tester, {
  SettingsDto? stored,
  int? pausedUntil,
}) {
  final harness = ScreenHarness();
  harness.translation.pausedUntil = pausedUntil;
  return openPage(tester, 'terjemahan', stored: stored, harness: harness);
}

void main() {
  test('every language has a name', () {
    for (final language in TranslationLanguageDto.values) {
      expect(translationLanguageNames[language], isNotEmpty);
    }
    expect(TranslationLanguageDto.values, hasLength(18));
  });

  test('the clock reads hours and minutes with a dot', () {
    expect(clockLabel(DateTime(2026, 1, 1, 9, 5)), '09.05');
    expect(clockLabel(DateTime(2026, 1, 1, 21, 40)), '21.40');
  });

  testWidgets('the row shows the chosen language and nothing about trouble', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Terjemahan otomatis'), findsOneWidget);
    expect(
      find.descendant(
        of: settingRow(SettingId.translation),
        matching: find.text('Indonesia'),
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Dicoba lagi pukul'), findsNothing);
  });

  testWidgets('a limited service says when it will be tried again', (
    tester,
  ) async {
    await open(tester, pausedUntil: 1700000000);
    expect(find.textContaining('Dicoba lagi pukul'), findsOneWidget);
  });

  testWidgets('the languages are picked from a bottom sheet', (tester) async {
    final harness = await open(tester);
    await openRow(tester, SettingId.translation);
    expect(find.text('Terjemahan otomatis'), findsNWidgets(2));
    await tester.tap(find.byKey(const Key('option-Jepang')));
    await tester.pumpAndSettle();
    expect(
      harness.settings.saves.single.translation,
      TranslationLanguageDto.japanese,
    );
    expect(find.byKey(const Key('option-Jepang')), findsNothing);
  });

  testWidgets('translation can be switched off from the sheet', (tester) async {
    final harness = await open(tester);
    await openRow(tester, SettingId.translation);
    await tester.tap(find.byKey(const Key('option-Mati')));
    await tester.pumpAndSettle();
    expect(
      harness.settings.saves.single.translation,
      TranslationLanguageDto.off,
    );
  });

  testWidgets('the other settings survive a language change', (tester) async {
    final harness = await open(
      tester,
      stored: defaultSettings.copyWith(
        homeFocus: HomeFocusDto.manga,
        accent: '#3B82F6',
      ),
    );
    await openRow(tester, SettingId.translation);
    await tester.tap(find.byKey(const Key('option-Korea')));
    await tester.pumpAndSettle();
    final saved = harness.settings.saves.single;
    expect(saved.homeFocus, HomeFocusDto.manga);
    expect(saved.accent, '#3B82F6');
    expect(saved.translation, TranslationLanguageDto.korean);
  });
}
