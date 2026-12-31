import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

Future<ScreenHarness> _open(WidgetTester tester) async {
  final harness = ScreenHarness();
  harness.films.cards = [filmNamed('Dune: Part Two', dune)];
  await harness.pump(tester, const SearchTabScreen());
  return harness;
}

Future<void> _pick(WidgetTester tester, String scope) async {
  await tester.tap(find.byKey(const Key('open-filters')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('scope-$scope')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('filter-apply')));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String text) async {
  await tester.enterText(find.byType(EditableText), text);
  await tester.pump(const Duration(milliseconds: 600));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('films can be browsed and searched on their own', (tester) async {
    final harness = await _open(tester);
    await _pick(tester, 'film');
    expect(find.text('Dune: Part Two'), findsOneWidget);
    expect(find.byKey(const Key('active-Film')), findsOneWidget);
    expect(find.byKey(const Key('filter-badge')), findsOneWidget);
    await _type(tester, 'dune');
    expect(harness.films.browsed.last.query, 'dune');
    await _pick(tester, 'series');
    expect(harness.films.browsed.last.kind, FilmKindDto.series);
    expect(harness.films.browsed.last.query, 'dune');
    await tester.tap(find.text('Dune: Part Two'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
  });

  testWidgets('typing stays with the chosen kind and words come along', (
    tester,
  ) async {
    final harness = await _open(tester);
    await _pick(tester, 'manga');
    await _type(tester, 'berserk');
    expect(harness.catalog.mangaSearches.last, 'berserk|1');
    await _pick(tester, 'novel');
    expect(harness.catalog.novelSearches.last, 'berserk|1');
  });

  testWidgets('the sheet only offers filters that fit the chosen kind', (
    tester,
  ) async {
    await _open(tester);
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('genre-Action')), findsOneWidget);
    await tester.tap(find.byKey(const Key('scope-series')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('genre-Action')), findsNothing);
    expect(find.byKey(const Key('scope-novel')), findsOneWidget);
  });

  testWidgets('removing the kind goes back to everything', (tester) async {
    await _open(tester);
    await _pick(tester, 'novel');
    await tester.tap(find.byKey(const Key('active-Novel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('active-Novel')), findsNothing);
    expect(find.byKey(const Key('filter-badge')), findsNothing);
  });
}
