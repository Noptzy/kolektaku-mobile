import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/setting_search.dart';
import 'package:kolektaku/features/settings/setting_words.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/features/settings/settings_pages.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/torrent.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

const _oldAddresses = {
  'beranda': SettingId.homeFocus,
  'tampilan': SettingId.accent,
  'terjemahan': SettingId.translation,
  'sumber-video': SettingId.animeSources,
  'subtitle': SettingId.subtitleSize,
  'pemutar': SettingId.quality,
  'pembaca': SettingId.continuous,
  'unduhan': SettingId.saveQuality,
  'torrent': SettingId.torrent,
  'data-latar': SettingId.prepare,
  'kelola-sumber': SettingId.animeSources,
  'data-judul': SettingId.tmdbKey,
};

void main() {
  test('every page has its own address', () {
    final slugs = {for (final page in SettingsPage.values) page.slug};
    expect(slugs, hasLength(SettingsPage.values.length));
    for (final page in SettingsPage.values) {
      expect(page.path, '/pengaturan/${page.slug}');
      expect(settingsPlaceOf(page.slug), (page: page, spot: null));
    }
    expect(settingsPlaceOf('tidak-ada').page, SettingsPage.watching);
  });

  test('every old address still leads to its setting', () {
    _oldAddresses.forEach((slug, id) {
      expect(settingsPlaceOf(slug), (page: id.page, spot: id), reason: slug);
    });
    expect(settingsPlaceOf('notifikasi').page, SettingsPage.news);
    expect(opensReleases('pembaruan'), isTrue);
    expect(opensReleases('tentang'), isTrue);
    expect(SettingsPage.catalogKeys.path, '/pengaturan/data-judul');
  });

  test('a computer never lands on the notification page', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(settingsPlaceOf('notifikasi').page, SettingsPage.watching);
    expect(findSettings('notifikasi'), isEmpty);
    debugDefaultTargetPlatformOverride = null;
  });

  test('every setting can be found by its own name', () {
    for (final id in SettingId.values) {
      expect(settingWords[id], isNotNull, reason: id.name);
      expect(findSettings(id.title), contains(id), reason: id.name);
      final link = Uri.parse(settingPath(id));
      final place = settingsPlaceOf(
        link.pathSegments.last,
        spot: link.queryParameters['setelan'],
      );
      expect(place, (page: id.page, spot: id));
    }
  });

  test('a name counts more than a hidden word', () {
    expect(findSettings('subtitle').first, SettingId.subtitle);
    expect(findSettings('kunci tmdb'), [SettingId.tmdbKey]);
    expect(findSettings('   '), isEmpty);
  });

  for (final page in SettingsPage.values) {
    testWidgets('every setting of ${page.title} is on its page', (
      tester,
    ) async {
      final harness = ScreenHarness();
      harness.torrent.stored = const TorrentSettingsDto(
        enabled: true,
        cacheMb: 1024,
      );
      await openPage(
        tester,
        page.slug,
        harness: harness,
        stored: defaultSettings.copyWith(
          subtitleBoxOpacity: SubtitleBoxOpacityDto.full,
        ),
      );
      for (final id in SettingId.values.where((one) => one.page == page)) {
        expect(settingRow(id), findsOneWidget, reason: id.name);
      }
    });
  }

  testWidgets('an address with a setting scrolls to it', (tester) async {
    await openPage(tester, 'data-judul', size: const Size(390, 844));
    final row = tester.getRect(settingRow(SettingId.tmdbKey));
    expect(row.top, greaterThan(272));
    expect(row.bottom, lessThan(844));
  });
}
