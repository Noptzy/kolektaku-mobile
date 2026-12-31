import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/accent_palette.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/hub/hub_summary.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/widgets/glass_choice.dart';
import 'package:kolektaku/widgets/glass_surface.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

void main() {
  test('the colour is named after its preset or called your own', () {
    expect(accentName(defaultSettings.accent), 'Kuning');
    expect(accentName('#3B82F6'), 'Biru');
    expect(accentName('#123456'), 'Warna sendiri');
  });

  testWidgets('tapping a preset saves its hex', (tester) async {
    final harness = await openPage(tester, 'aplikasi');
    await pickSwatch(tester, SettingId.accent, '#3B82F6');
    expect(harness.settings.saves.single.accent, '#3B82F6');
  });

  testWidgets('the default yellow can be chosen again', (tester) async {
    final harness = await openPage(
      tester,
      'aplikasi',
      stored: defaultSettings.copyWith(accent: '#3B82F6'),
    );
    final yellow = accentToHex(defaultAccentColor);
    await pickSwatch(tester, SettingId.accent, yellow);
    expect(harness.settings.saves.single.accent, yellow);
  });

  testWidgets('sliding the hue saves a new colour once, on release', (
    tester,
  ) async {
    final harness = await openPage(tester, 'aplikasi');
    await tester.drag(find.byKey(const Key('hue-bar')), const Offset(80, 0));
    await tester.pumpAndSettle();
    final saved = harness.settings.saves.single.accent;
    expect(parseAccentHex(saved), isNotNull);
    expect(saved, isNot(defaultSettings.accent));
  });

  testWidgets('the glass effect can be switched off', (tester) async {
    final harness = await openPage(tester, 'aplikasi');
    expect(isOn(tester, SettingId.glass), isTrue);
    await openRow(tester, SettingId.glass);
    expect(harness.settings.saves.single.glassEffect, isFalse);
    expect(isOn(tester, SettingId.glass), isFalse);
  });

  testWidgets('without the effect glass becomes a plain surface', (
    tester,
  ) async {
    Widget glass(bool on) => GlassChoice(
      on: on,
      child: const GlassSurface(
        radius: BorderRadius.zero,
        child: SizedBox.square(dimension: 40),
      ),
    );
    await ScreenHarness().pump(tester, glass(true));
    expect(find.byType(BackdropFilter), findsOneWidget);
    await ScreenHarness().pump(tester, glass(false));
    expect(find.byType(BackdropFilter), findsNothing);
  });
}
