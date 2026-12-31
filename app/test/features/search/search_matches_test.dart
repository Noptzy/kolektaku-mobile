import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/search/people_search_providers.dart';
import 'package:kolektaku/features/search/person_row.dart';
import 'package:kolektaku/features/search/search_notifier.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/features/search/side_matches.dart';
import 'package:kolektaku/features/search/title_grid.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/profile.dart';
import 'package:kolektaku/src/rust/dto/profile_summary.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import 'search_support.dart';

ProfileSummaryDto person(ProfileKindDto kind, int id, String name) =>
    ProfileSummaryDto(kind: kind, id: BigInt.from(id), name: name);

Future<ScreenHarness> open(
  WidgetTester tester, {
  void Function(ScreenHarness harness)? prepare,
}) async {
  final harness = ScreenHarness();
  harness.catalog.searchResult = page([card(1, title: 'Hasil Anime')]);
  prepare?.call(harness);
  await harness.pump(tester, const SearchTabScreen());
  return harness;
}

Future<void> type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(EditableText), text);
  await tester.pump(searchDebounce + const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
}

void main() {
  group('namesMatching', () {
    final people = [
      person(ProfileKindDto.studio, 1, 'Studio Ghibli'),
      person(ProfileKindDto.studio, 2, 'Kyoto Animation'),
      person(ProfileKindDto.character, 3, 'Nezuko Kamado'),
    ];

    test('keeps only the names that contain every typed word', () {
      expect(namesMatching(people, 'ghibli').map((p) => p.name), [
        'Studio Ghibli',
      ]);
      expect(namesMatching(people, 'KAMADO nezuko').map((p) => p.name), [
        'Nezuko Kamado',
      ]);
      expect(namesMatching(people, 'ghibli kyoto'), isEmpty);
    });

    test('a blank search matches nobody', () {
      expect(namesMatching(people, '   '), isEmpty);
    });
  });

  group('one box finds everything', () {
    testWidgets('a studio name shows the studio above the anime', (
      tester,
    ) async {
      await open(
        tester,
        prepare: (harness) => harness.catalog.peopleResult = [
          person(ProfileKindDto.studio, 21, 'Studio Ghibli'),
        ],
      );
      await type(tester, 'ghibli');
      expect(find.text('Studio Ghibli'), findsOneWidget);
      final studioAt = tester.getTopLeft(find.byType(PersonRow).first).dy;
      final animeAt = tester.getTopLeft(find.text('Hasil Anime')).dy;
      expect(studioAt, lessThan(animeAt));
    });

    testWidgets('characters and staff are separated under their own headings', (
      tester,
    ) async {
      await open(
        tester,
        prepare: (harness) {
          harness.catalog.onPeople = (kind, query) async => switch (kind) {
            ProfileKindDto.character => [
              person(ProfileKindDto.character, 1, 'Nezuko Kamado'),
            ],
            ProfileKindDto.staff => [
              person(ProfileKindDto.staff, 2, 'Nezuko Voice'),
            ],
            ProfileKindDto.studio => const [],
          };
        },
      );
      await type(tester, 'nezuko');
      expect(find.text('Karakter'), findsOneWidget);
      expect(find.text('Staf'), findsOneWidget);
      expect(find.text('Studio'), findsNothing);
      expect(find.text('Nezuko Kamado'), findsOneWidget);
      expect(find.text('Nezuko Voice'), findsOneWidget);
    });

    testWidgets('names that do not contain the words are not shown', (
      tester,
    ) async {
      await open(
        tester,
        prepare: (harness) => harness.catalog.peopleResult = [
          person(ProfileKindDto.studio, 5, 'Bones'),
        ],
      );
      await type(tester, 'naruto');
      expect(find.byType(PersonRow), findsNothing);
      expect(find.text('Hasil Anime'), findsOneWidget);
    });

    testWidgets('every kind that matches shares one counted grid', (
      tester,
    ) async {
      final harness = await open(
        tester,
        prepare: (harness) {
          harness.catalog.mangaSearchResult = page([
            card(7, title: 'Manga Cocok', format: 'MANGA'),
          ]);
          harness.catalog.novelSearchResult = page([
            card(8, title: 'Novel Cocok', format: 'NOVEL'),
          ]);
          harness.films.cards = [filmNamed('Dune: Part Two', dune)];
        },
      );
      await type(tester, 'berserk');
      expect(find.byType(TitleGrid), findsOneWidget);
      expect(find.text('4 judul'), findsOneWidget);
      for (final title in ['Hasil Anime', 'Dune: Part Two', 'Novel Cocok']) {
        expect(find.text(title), findsOneWidget, reason: title);
      }
      await tester.tap(find.text('Manga Cocok'));
      await tester.pumpAndSettle();
      final request = harness.visits.single.extra! as DetailRequest;
      expect(request.kind, MediaKindDto.manga);
    });

    testWidgets('a film found among them opens the film page', (tester) async {
      final harness = await open(
        tester,
        prepare: (harness) =>
            harness.films.cards = [filmNamed('Dune: Part Two', dune)],
      );
      await type(tester, 'dune');
      await tester.tap(find.text('Dune: Part Two').first);
      await tester.pumpAndSettle();
      expect(harness.visits.single.path, Routes.film);
    });

    testWidgets('a slow side lookup does not hold back the anime for long', (
      tester,
    ) async {
      final slow = Completer<List<ProfileSummaryDto>>();
      final harness = ScreenHarness();
      harness.catalog.searchResult = page([card(1, title: 'Hasil Anime')]);
      harness.catalog.onPeople = (kind, query) => slow.future;
      await harness.pump(tester, const SearchTabScreen());
      await tester.enterText(find.byType(EditableText), 'berserk');
      await tester.pump(searchDebounce + const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Hasil Anime'), findsNothing);
      await tester.pump(matchPatience);
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Hasil Anime'), findsOneWidget);
      slow.complete(const []);
      await tester.pumpAndSettle();
    });

    testWidgets('a short text does not ask for people or manga', (
      tester,
    ) async {
      final harness = await open(tester);
      await type(tester, 'ab');
      expect(harness.catalog.peopleAsks, isEmpty);
      expect(harness.catalog.mangaSearches, isEmpty);
      expect(harness.catalog.novelSearches, isEmpty);
    });

    testWidgets('failures on the side lookups never hide the anime', (
      tester,
    ) async {
      await open(
        tester,
        prepare: (harness) => harness.catalog.peopleError = StateError('down'),
      );
      await type(tester, 'ghibli');
      expect(find.byType(PersonRow), findsNothing);
      expect(find.text('Hasil Anime'), findsOneWidget);
    });

    testWidgets('active filters hide the side matches and keep browsing', (
      tester,
    ) async {
      final harness = await open(
        tester,
        prepare: (harness) {
          harness.catalog.peopleResult = [
            person(ProfileKindDto.studio, 21, 'Studio Ghibli'),
          ];
          harness.catalog.discoverResult = page([
            card(2, title: 'Hasil Filter'),
          ]);
        },
      );
      await type(tester, 'ghibli');
      expect(find.byType(PersonRow), findsOneWidget);
      await tester.tap(find.byKey(const Key('open-filters')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('genre-Drama')));
      await tester.tap(find.byKey(const Key('genre-Drama')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('filter-apply')));
      await tester.pumpAndSettle();
      expect(find.byType(PersonRow), findsNothing);
      expect(find.text('Hasil Filter'), findsOneWidget);
      expect(harness.catalog.discoverAsks.last['genre'], 'Drama');
    });
  });
}
