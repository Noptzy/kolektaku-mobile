import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/settings_pages.dart';

import '../support/app_shots.dart';
import '../support/screen_shots.dart';
import '../support/settings_pictures.dart';

void main() {
  setUpAll(loadDesignFonts);

  shotSizes.forEach((device, size) {
    final phone = device == 'hp';

    Future<void> open(WidgetTester tester, String at) async {
      await openWholeApp(
        tester,
        at: at,
        size: size,
        harness: settingsHarness(),
      );
      await loadSettingsPictures(tester);
    }

    testWidgets('pengaturan di $device', (tester) async {
      debugDefaultTargetPlatformOverride = phone
          ? TargetPlatform.android
          : TargetPlatform.windows;
      await open(tester, '/pengaturan');
      await shoot('$device-pengaturan');
      expect(find.text('Pengaturan'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('lembar pengaturan di $device', (tester) async {
      await open(tester, '/pengaturan/kelola-sumber');
      final row = find.byKey(const Key('setting-animeSources'));
      await tester.ensureVisible(row);
      await tester.pump();
      await tester.tap(row);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const Key('main-a2')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      await shoot('$device-pengaturan-sumber');
      expect(find.text('Sumber anime'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await open(tester, '/pengaturan/pembaruan');
      await loadSettingsPictures(tester);
      await tester.tap(find.byKey(const Key('release-0.8.4')));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));
      await shoot('$device-pengaturan-rilis');
      expect(find.text('Catatan rilis'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
    });

    for (final page in SettingsPage.values) {
      if (!phone && page == SettingsPage.news) continue;
      testWidgets('${page.title} di $device', (tester) async {
        debugDefaultTargetPlatformOverride = phone
            ? TargetPlatform.android
            : TargetPlatform.windows;
        await open(tester, page.path);
        await shoot('$device-pengaturan-${page.slug}');
        await scrollShot(tester, 440);
        await tester.pump(const Duration(milliseconds: 300));
        await shoot('$device-pengaturan-${page.slug}', page: 2);
        expect(find.text(page.title), findsWidgets);
        await tester.pumpWidget(const SizedBox());
        debugDefaultTargetPlatformOverride = null;
      });
    }
  });

  testWidgets('huruf besar di HP kecil', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (index, slug) in ['menonton', 'membaca'].indexed) {
      await openWholeApp(
        tester,
        at: '/pengaturan/$slug',
        size: const Size(360, 780),
        harness: settingsHarness(),
      );
      await loadSettingsPictures(tester);
      await shoot('hp-pengaturan-besar', page: index * 2 + 1);
      await scrollShot(tester, 430);
      await tester.pump(const Duration(milliseconds: 300));
      await shoot('hp-pengaturan-besar', page: index * 2 + 2);
      await tester.pumpWidget(const SizedBox());
    }
    expect(find.byType(SizedBox), findsOneWidget);
  });
}
