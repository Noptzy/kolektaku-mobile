import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/hub/hub_summary.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/settings/settings_logic.dart';
import 'package:kolektaku/features/settings/settings_pages.dart';
import 'package:kolektaku/features/settings/settings_screen.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

Future<ScreenHarness> open(
  WidgetTester tester, {
  List<SourceStatusDto> sources = const [],
  SettingsDto? stored,
  Size size = const Size(390, 844),
}) async {
  stopMotion(tester);
  final harness = ScreenHarness();
  harness.sources.statuses = sources;
  if (stored != null) harness.settings.stored = stored;
  await harness.pump(
    tester,
    const SettingsScreen(),
    size: size,
    extra: [appVersionProvider.overrideWith((ref) async => '2.0.0-rc1')],
  );
  return harness;
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byKey(const Key('settings-search')), text);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the phone lists one row per page', (tester) async {
    await open(tester);
    expect(find.text('Pengaturan'), findsOneWidget);
    for (final page in SettingsPage.values) {
      expect(find.byKey(Key('settings-row-${page.slug}')), findsOneWidget);
    }
    expect(find.byKey(const Key('offline-mode')), findsOneWidget);
    expect(find.text('Kolektaku 2.0.0-rc1'), findsOneWidget);
  });

  testWidgets('each row shows what is currently chosen', (tester) async {
    await open(tester, sources: [status('a'), status('b', enabled: false)]);
    expect(find.text('Subtitle Indonesia'), findsOneWidget);
    expect(find.text('Komik digulir · huruf sedang'), findsOneWidget);
    expect(find.text('Kuning · 1 sumber aktif'), findsOneWidget);
  });

  test('the summaries follow the stored settings', () {
    final now = defaultSettings.copyWith(
      subtitleLanguage: SubtitleLanguageDto.english,
      quality: QualityDto.p720,
      comicView: ComicViewDto.single,
      readingSize: ReadingSizeDto.largest,
    );
    expect(watchingSummary(now), 'Subtitle Inggris · 720p');
    expect(readingSummary(now), 'Komik 1 halaman · huruf sangat besar');
    final off = now.copyWith(
      subtitleLanguage: SubtitleLanguageDto.off,
      quality: QualityDto.auto,
    );
    expect(watchingSummary(off), 'Subtitle mati');
  });

  testWidgets('tapping a row opens its own page', (tester) async {
    final harness = await open(tester);
    await tester.tap(find.byKey(const Key('settings-row-membaca')));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, SettingsPage.reading.path);
  });

  testWidgets('searching finds a setting and opens it', (tester) async {
    final harness = await open(tester);
    await type(tester, 'dubbing');
    expect(find.byKey(const Key('settings-row-menonton')), findsNothing);
    await tester.tap(find.byKey(const Key('found-voice')));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, '/pengaturan/menonton');
  });

  testWidgets('searching finds offline mode and the release notes too', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'offline');
    expect(find.byKey(const Key('offline-mode')), findsOneWidget);
    await type(tester, 'versi');
    expect(find.byKey(const Key('release-row')), findsOneWidget);
  });

  testWidgets('a search without a match says so and can be cleared', (
    tester,
  ) async {
    await open(tester);
    await type(tester, 'zzz');
    expect(find.text('Tidak ada setelan “zzz”.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-search-clear')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-row-menonton')), findsOneWidget);
  });

  group('a wide window', () {
    const size = Size(1440, 900);

    testWidgets('keeps the list beside the page and switches in place', (
      tester,
    ) async {
      final harness = await open(tester, size: size);
      expect(settingRow(SettingId.voice), findsOneWidget);
      await tester.tap(find.byKey(const Key('settings-row-membaca')));
      await tester.pumpAndSettle();
      expect(settingRow(SettingId.voice), findsNothing);
      expect(settingRow(SettingId.readingPaper), findsOneWidget);
      expect(harness.visits, isEmpty);
    });

    testWidgets('searches from the keyboard and jumps to the setting', (
      tester,
    ) async {
      await open(tester, size: size);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await tester.pumpAndSettle();
      final field = tester.widget<EditableText>(find.byType(EditableText));
      expect(field.focusNode.hasFocus, isTrue);
      await type(tester, 'kertas');
      await tester.tap(find.byKey(const Key('found-readingPaper')));
      await tester.pumpAndSettle();
      expect(settingRow(SettingId.readingPaper), findsOneWidget);
      expect(find.byKey(const Key('found-readingPaper')), findsNothing);
    });

    testWidgets('leaves notifications out where they cannot work', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      await open(tester, size: size);
      expect(find.byKey(const Key('settings-row-notifikasi')), findsNothing);
      debugDefaultTargetPlatformOverride = null;
    });
  });
}
