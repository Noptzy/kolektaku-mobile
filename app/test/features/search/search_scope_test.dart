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
  final tab = find.byKey(Key('search-scope-$scope'));
  await tester.ensureVisible(tab);
  await tester.tap(tab);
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
    expect(find.byKey(const Key('open-filters')), findsNothing);
    await _type(tester, 'dune');
    expect(harness.films.browsed.last.query, 'dune');
    await tester.tap(find.byKey(const Key('film-kind-series')));
    await tester.pumpAndSettle();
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
    expect(find.byKey(const Key('film-matches')), findsNothing);
  });
}
