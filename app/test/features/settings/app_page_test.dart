import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/settings/history_eraser.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/src/rust/dto/catalog_keys.dart';
import 'package:kolektaku/src/rust/dto/torrent.dart';
import 'package:kolektaku/widgets/swipe_toast.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

Finder _value(SettingId id, String text) =>
    find.descendant(of: settingRow(id), matching: find.text(text));

Future<void> press(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

void main() {
  group('torrent', () {
    Future<ScreenHarness> open(WidgetTester tester, {required bool on}) {
      final harness = ScreenHarness();
      harness.torrent.stored = TorrentSettingsDto(enabled: on, cacheMb: 2048);
      return openPage(tester, 'torrent', harness: harness);
    }

    testWidgets('switching it on explains the cost and then saves', (
      tester,
    ) async {
      final harness = await open(tester, on: false);
      expect(settingRow(SettingId.torrentCache), findsNothing);
      await openRow(tester, SettingId.torrent);
      expect(find.text('Nyalakan torrent?'), findsOneWidget);
      expect(find.textContaining('alamat IP'), findsOneWidget);
      await press(tester, 'confirm-ok');
      expect(harness.torrent.saved.single.enabled, isTrue);
      expect(harness.torrent.saved.single.cacheMb, 2048);
    });

    testWidgets('declining keeps it off', (tester) async {
      final harness = await open(tester, on: false);
      await openRow(tester, SettingId.torrent);
      await press(tester, 'confirm-cancel');
      expect(harness.torrent.saved, isEmpty);
    });

    testWidgets('the cache limit can change while it is on', (tester) async {
      final harness = await open(tester, on: true);
      await choose(tester, SettingId.torrentCache, '4 GB');
      expect(harness.torrent.saved.single.cacheMb, 4096);
      expect(harness.torrent.saved.single.enabled, isTrue);
    });
  });

  group('keys', () {
    Future<void> submit(WidgetTester tester, String key) async {
      await tester.enterText(find.byType(ShadInput), key);
      await press(tester, 'key-save');
    }

    testWidgets('a saved key becomes active and can be taken back', (
      tester,
    ) async {
      final harness = await openPage(tester, 'data-judul');
      expect(_value(SettingId.tmdbKey, 'Belum ada'), findsOneWidget);
      await openRow(tester, SettingId.tmdbKey);
      await submit(tester, 'uji');
      expect(harness.catalogKeys.saved[CatalogServiceDto.tmdb], 'uji');
      expect(_value(SettingId.tmdbKey, 'Terpasang'), findsOneWidget);
      expect(_value(SettingId.malKey, 'Belum ada'), findsOneWidget);
      await openRow(tester, SettingId.tmdbKey);
      await press(tester, 'confirm-ok');
      expect(harness.catalogKeys.saved, isEmpty);
      expect(_value(SettingId.tmdbKey, 'Belum ada'), findsOneWidget);
    });

    testWidgets('a rejected key is explained and not kept', (tester) async {
      final harness = await openPage(tester, 'data-judul');
      harness.catalogKeys.verdict = KeyVerdictDto.rejected;
      await openRow(tester, SettingId.tmdbKey);
      await submit(tester, 'salah');
      expect(harness.catalogKeys.saved, isEmpty);
      expect(find.textContaining('menolak kunci ini'), findsOneWidget);
    });

    testWidgets('an empty field asks nothing', (tester) async {
      final harness = await openPage(tester, 'data-judul');
      await openRow(tester, SettingId.malKey);
      await submit(tester, '  ');
      expect(harness.catalogKeys.saved, isEmpty);
      expect(find.byKey(const Key('key-save')), findsOneWidget);
    });
  });

  group('history', () {
    testWidgets('is erased only after the chance to undo has passed', (
      tester,
    ) async {
      final harness = await openPage(tester, 'aplikasi');
      await tester.ensureVisible(find.byKey(const Key('run-history')));
      await tester.tap(find.byKey(const Key('run-history')));
      await tester.pump();
      expect(find.text('Riwayat dihapus.'), findsOneWidget);
      expect(harness.library.cleared, isEmpty);
      await tester.pump(swipeToastDuration + eraseDelay);
      await tester.pumpAndSettle();
      expect(harness.library.cleared, hasLength(3));
    });

    testWidgets('leaving the page erases it at once', (tester) async {
      final harness = await openPage(tester, 'aplikasi');
      await tester.ensureVisible(find.byKey(const Key('run-history')));
      await tester.tap(find.byKey(const Key('run-history')));
      await tester.pump(const Duration(milliseconds: 600));
      expect(harness.library.cleared, isEmpty);
      await openRow(tester, SettingId.downloads);
      expect(harness.library.cleared, hasLength(3));
    });

    testWidgets('undoing keeps everything', (tester) async {
      final harness = await openPage(tester, 'aplikasi');
      await tester.ensureVisible(find.byKey(const Key('run-history')));
      await tester.tap(find.byKey(const Key('run-history')));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Urungkan'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 10));
      expect(harness.library.cleared, isEmpty);
    });
  });
}
