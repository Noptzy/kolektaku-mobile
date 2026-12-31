import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/search/search_notifier.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import '../search/search_support.dart';

Future<ScreenHarness> _search(
  WidgetTester tester,
  void Function(FakeFilmGateway films) prepare,
) async {
  final harness = ScreenHarness();
  harness.catalog.searchResult = page([card(1, title: 'Hasil Anime')]);
  prepare(harness.films);
  await harness.pump(tester, const SearchTabScreen());
  await tester.enterText(find.byType(EditableText), 'dune');
  await tester.pump(searchDebounce + const Duration(milliseconds: 50));
  await tester.pumpAndSettle();
  return harness;
}

void _dune(FakeFilmGateway films) => films
  ..onlyKind = FilmKindDto.movie
  ..cards = [filmNamed('Dune: Part Two', dune)];

void main() {
  testWidgets('a film is found from the usual search page', (tester) async {
    final harness = await _search(tester, _dune);
    await tester.tap(find.text('Dune: Part Two'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
    expect(harness.visits.single.extra, dune);
  });

  testWidgets('the film kind goes on with the same words', (tester) async {
    final harness = await _search(tester, _dune);
    for (final key in ['open-filters', 'scope-film', 'filter-apply']) {
      await tester.tap(find.byKey(Key(key)));
      await tester.pumpAndSettle();
    }
    expect(harness.films.browsed.last.query, 'dune');
    expect(harness.films.browsed.last.kind, FilmKindDto.movie);
    expect(find.text('Dune: Part Two'), findsOneWidget);
  });

  testWidgets('without a key the anime results still show', (tester) async {
    await _search(tester, (films) => films.error = StateError('no key'));
    expect(find.text('Hasil Anime'), findsOneWidget);
  });
}
