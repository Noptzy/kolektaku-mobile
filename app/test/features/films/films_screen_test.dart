import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/films/films_screen.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/error.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

Future<ScreenHarness> _open(
  WidgetTester tester, [
  void Function(FakeFilmGateway films)? prepare,
]) async {
  final harness = ScreenHarness();
  harness.films.cards = [filmNamed('Dune: Part Two', dune)];
  prepare?.call(harness.films);
  await harness.pump(tester, const FilmsScreen());
  return harness;
}

void main() {
  testWidgets('shows films and opens one', (tester) async {
    final harness = await _open(tester);
    expect(harness.films.browsed.single.kind, FilmKindDto.movie);
    await tester.tap(find.text('Dune: Part Two'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
    expect(harness.visits.single.extra, dune);
  });

  testWidgets('switches to series and to another order', (tester) async {
    final harness = await _open(tester);
    await tester.tap(find.byKey(const Key('film-kind-series')));
    await tester.pumpAndSettle();
    expect(harness.films.browsed.last.kind, FilmKindDto.series);
    await tester.tap(find.byKey(const Key('open-filters')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skor tertinggi'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan'));
    await tester.pumpAndSettle();
    expect(harness.films.browsed.last.shelf, FilmShelfDto.topRated);
    expect(harness.films.browsed.last.kind, FilmKindDto.series);
  });

  testWidgets('searches after a short pause', (tester) async {
    final harness = await _open(tester);
    await tester.enterText(find.byType(ShadInput), 'dune');
    await tester.pump(const Duration(milliseconds: 100));
    expect(harness.films.browsed, hasLength(1));
    await tester.pumpAndSettle(const Duration(milliseconds: 500));
    expect(harness.films.browsed.last.query, 'dune');
    await tester.tap(find.byKey(const Key('clear-film-search')));
    await tester.pumpAndSettle();
    expect(harness.films.browsed.last.query, '');
  });

  testWidgets('starts with the words it was opened with', (tester) async {
    final harness = ScreenHarness();
    await harness.pump(tester, const FilmsScreen(query: 'dune'));
    expect(harness.films.browsed.last.query, 'dune');
    expect(find.text('dune'), findsOneWidget);
  });

  testWidgets('says when nothing is found', (tester) async {
    await _open(tester, (films) => films.cards = const []);
    expect(find.text('Judul tidak ditemukan'), findsOneWidget);
  });

  testWidgets('asks for the key and tries again after it', (tester) async {
    final harness = await _open(tester, (films) {
      films.error = const BridgeError(
        kind: BridgeErrorKind.unsupported,
        detail: 'no key',
      );
    });
    expect(find.text('Isi kunci TMDB dulu'), findsOneWidget);
    await tester.tap(find.text('Isi kunci'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, '/pengaturan/data-judul');
  });

  testWidgets('a film that was started can be opened or removed', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      (films) => films.watched = [watchedFilm(breakingBad, episode: 2)],
    );
    expect(find.text('Lanjut nonton'), findsOneWidget);
    await tester.tap(find.text('Judul tersimpan'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.extra, breakingBad);
  });
}
