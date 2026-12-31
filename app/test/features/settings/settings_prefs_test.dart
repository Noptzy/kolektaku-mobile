import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/settings/setting_id.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/screen_harness.dart';
import 'settings_support.dart';

void main() {
  group('home preference', () {
    testWidgets('anime is the default choice', (tester) async {
      await openPage(tester, 'beranda');
      expect(
        chosen<HomeFocusDto>(tester, SettingId.homeFocus),
        HomeFocusDto.anime,
      );
    });

    testWidgets('choosing manga is saved', (tester) async {
      final harness = await openPage(tester, 'beranda');
      await choose(tester, SettingId.homeFocus, 'Komik');
      expect(harness.settings.saves.single.homeFocus, HomeFocusDto.manga);
      expect(
        chosen<HomeFocusDto>(tester, SettingId.homeFocus),
        HomeFocusDto.manga,
      );
    });

    testWidgets('a stored choice is shown when the screen opens', (
      tester,
    ) async {
      await openPage(
        tester,
        'beranda',
        stored: defaultSettings.copyWith(homeFocus: HomeFocusDto.manga),
      );
      expect(
        chosen<HomeFocusDto>(tester, SettingId.homeFocus),
        HomeFocusDto.manga,
      );
    });

    testWidgets('a failed save puts the old choice back', (tester) async {
      final harness = await openPage(tester, 'beranda');
      harness.settings.failSaves = true;
      await choose(tester, SettingId.homeFocus, 'Komik');
      expect(
        chosen<HomeFocusDto>(tester, SettingId.homeFocus),
        HomeFocusDto.anime,
      );
    });
  });

  group('preferred anime source', () {
    final sources = [
      status('first', summary: 'Subtitle Indonesia selalu tersedia.'),
      status('second', summary: 'Kebanyakan subtitle Inggris.'),
      status('komik', kind: MediaKindDto.manga),
    ];

    Future<ScreenHarness> open(
      WidgetTester tester, {
      SettingsDto? stored,
    }) async {
      final harness = await openPage(
        tester,
        'sumber-video',
        sources: sources,
        stored: stored,
      );
      await openRow(tester, SettingId.animeSources);
      return harness;
    }

    Future<void> pick(WidgetTester tester, String id) async {
      await tester.tap(find.byKey(Key('main-$id')));
      await tester.pumpAndSettle();
    }

    testWidgets('automatic is offered and each difference is explained', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('Otomatis'), findsWidgets);
      expect(find.text('Subtitle Indonesia selalu tersedia.'), findsOneWidget);
      expect(find.text('Kebanyakan subtitle Inggris.'), findsOneWidget);
      expect(find.textContaining('Rahasia'), findsNothing);
    });

    testWidgets('choosing the second source saves its id', (tester) async {
      final harness = await open(tester);
      await pick(tester, 'second');
      expect(harness.settings.saves.single.animeSource, 'second');
      expect(find.text('Dicoba dulu'), findsOneWidget);
    });

    testWidgets('choosing automatic clears the preference', (tester) async {
      final harness = await open(tester);
      await pick(tester, 'second');
      await pick(tester, 'auto');
      expect(harness.settings.saves.last.animeSource, isNull);
    });

    testWidgets('the other settings survive a source change', (tester) async {
      final harness = await open(
        tester,
        stored: defaultSettings.copyWith(homeFocus: HomeFocusDto.manga),
      );
      await pick(tester, 'first');
      expect(harness.settings.saves.last.homeFocus, HomeFocusDto.manga);
      expect(harness.settings.saves.last.animeSource, 'first');
    });

    testWidgets('switching the chosen source off returns to automatic', (
      tester,
    ) async {
      final harness = await open(
        tester,
        stored: defaultSettings.withAnimeSource('second'),
      );
      await tester.tap(find.byKey(const Key('switch-second')));
      await tester.pumpAndSettle();
      expect(harness.sources.toggles, ['second|false']);
      expect(harness.settings.saves.last.animeSource, isNull);
    });

    testWidgets('comic sources are not offered as a video source', (
      tester,
    ) async {
      await open(tester);
      expect(find.byKey(const Key('main-komik')), findsNothing);
      Navigator.of(tester.element(find.text('Sumber anime'))).pop();
      await tester.pumpAndSettle();
      await openRow(tester, SettingId.comicSources);
      expect(find.byKey(const Key('main-komik')), findsOneWidget);
      expect(find.text('Otomatis'), findsNothing);
    });
  });
}
