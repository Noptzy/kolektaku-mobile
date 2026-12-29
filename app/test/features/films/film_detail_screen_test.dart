import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/films/film_detail_screen.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

Future<ScreenHarness> _open(
  WidgetTester tester,
  FilmRefDto film, [
  void Function(FakeFilmGateway films)? prepare,
]) async {
  final harness = ScreenHarness();
  prepare?.call(harness.films);
  await harness.pump(tester, FilmDetailScreen(film: film));
  return harness;
}

void _twoSeasons(FakeFilmGateway films) => films
  ..seasons = const [
    FilmSeasonDto(number: 1, name: 'Season 1', episodeCount: 1),
    FilmSeasonDto(number: 2, name: 'Season 2', episodeCount: 1),
  ]
  ..episodeList = const [FilmEpisodeDto(number: 1, title: 'Awal')];

void main() {
  testWidgets('a movie shows its facts and plays', (tester) async {
    final harness = await _open(tester, dune);
    expect(find.text('Dune: Part Two'), findsOneWidget);
    expect(find.textContaining('2 jam 47 menit'), findsOneWidget);
    expect(find.byKey(const Key('pick-season')), findsNothing);
    await tester.tap(find.text('Tonton film'));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.filmWatch);
    expect((visit.extra! as WatchRequest).film!.reference, dune);
  });

  testWidgets('a series lists the episodes of the picked season', (
    tester,
  ) async {
    final harness = await _open(tester, breakingBad, _twoSeasons);
    expect(harness.films.seasonsAsked, [1]);
    await tester.ensureVisible(find.byKey(const Key('pick-season')));
    await tester.ensureVisible(find.byKey(const Key('season-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('season-2')));
    await tester.pumpAndSettle();
    expect(harness.films.seasonsAsked, [1, 2]);
    final row = find.textContaining('Awal');
    await tester.ensureVisible(row);
    await tester.pumpAndSettle();
    await tester.tap(row);
    await tester.pumpAndSettle();
    final request = harness.visits.single.extra! as WatchRequest;
    expect(request.film!.season, 2);
    expect(request.episode, 1);
  });

  testWidgets('goes back to the season that was being watched', (tester) async {
    final harness = await _open(tester, breakingBad, (films) {
      _twoSeasons(films);
      films.watched = [watchedFilm(breakingBad, season: 2, episode: 1)];
    });
    expect(harness.films.seasonsAsked.last, 2);
    expect(find.text('Lanjut musim 2 ep 1'), findsOneWidget);
  });

  testWidgets('a failure can be tried again', (tester) async {
    final harness = await _open(
      tester,
      dune,
      (films) => films.error = StateError('putus'),
    );
    harness.films.error = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Tonton film'), findsOneWidget);
  });
}
