import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/country_names.dart';
import 'package:kolektaku/core/dates.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/units/episode_tile.dart';
import 'package:kolektaku/features/films/film_detail_screen.dart';
import 'package:kolektaku/features/films/film_info_rows.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/film_facts.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

const _running = FilmFactsDto(
  crew: [],
  firms: [],
  status: FilmStatusDto.running,
  firstDay: 20190,
  lastDay: 20220,
  makers: ['Shin Won-ho'],
  networks: ['tvN'],
  studios: ['Egg Is Coming'],
  countries: [FilmCountryDto(code: 'KR', name: 'South Korea')],
  language: 'ko',
  ageRating: '15',
  episodeCount: 12,
  upcoming: UpcomingEpisodeDto(season: 1, number: 5, airDay: 20210),
);

FilmDetailDto _detail(FilmRefDto film, FilmFactsDto facts) => FilmDetailDto(
  card: filmNamed('Judul', film),
  overview: '',
  genres: const [],
  minutes: 80,
  seasons: const [],
  facts: facts,
  cast: const [],
  related: const [],
  links: const [],
);

Future<ScreenHarness> _open(WidgetTester tester, FilmRefDto film) async {
  final harness = ScreenHarness();
  harness.films
    ..facts = _running
    ..cast = [
      CastMemberDto(
        id: BigInt.one,
        name: 'Go Youn-jung',
        character: 'Oh Yi-young',
      ),
    ]
    ..related = [filmNamed('Hospital Playlist', breakingBad)];
  if (film.kind == FilmKindDto.series) {
    harness.films
      ..seasons = const [
        FilmSeasonDto(number: 1, name: 'Season 1', episodeCount: 2),
      ]
      ..episodeList = const [
        FilmEpisodeDto(
          number: 1,
          title: 'Awal',
          overview: 'Hari pertama di rumah sakit.',
          minutes: 80,
          airDay: 20190,
        ),
      ];
  }
  await harness.pump(tester, FilmDetailScreen(film: film));
  return harness;
}

Future<void> _reach(WidgetTester tester, Finder wanted) async {
  await tester.scrollUntilVisible(
    wanted,
    150,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  test('days since 1970 read as a date', () {
    expect(formatDay(0), '1 Jan 1970');
    expect(formatDay(20190), '12 Apr 2025');
  });

  test('known countries are named in Indonesian', () {
    expect(countryName('KR', 'South Korea'), 'Korea Selatan');
    expect(countryName('XX', 'Elsewhere'), 'Elsewhere');
  });

  test('the info of a running series has no end date', () {
    final rows = Map.fromEntries([
      for (final row in filmInfoRows(_detail(breakingBad, _running)))
        MapEntry(row.name, row.text),
    ]);
    expect(rows['Tayang'], 'Sejak 12 Apr 2025');
    expect(rows['Jumlah'], '12 episode');
    expect(rows['Jaringan'], 'tvN');
    expect(rows['Studio'], 'Egg Is Coming');
    expect(rows['Batas usia'], '15');
    expect(rows['Tayang berikutnya'], 'Musim 1 episode 5, 2 Mei 2025');
    expect(rows['Kreator'], 'Shin Won-ho');
    expect(rows['Negara'], 'Korea Selatan');
    expect(rows['Bahasa'], 'Korea');
  });

  test('a movie names its director and unknown facts are left out', () {
    const facts = FilmFactsDto(
      crew: [],
      firms: [],
      status: FilmStatusDto.released,
      makers: ['Denis Villeneuve'],
      networks: [],
      studios: [],
      countries: [],
    );
    final labels = [
      for (final row in filmInfoRows(_detail(dune, facts))) row.name,
    ];
    expect(labels, ['Rilis', 'Sutradara']);
  });

  testWidgets('episodes tell their length, date, and story', (tester) async {
    await _open(tester, breakingBad);
    expect(find.text('Episode 5 musim 1 tayang 2 Mei 2025'), findsOneWidget);
    await _reach(tester, find.text('Hari pertama di rumah sakit.'));
    expect(find.text('Episode 1 · 80 mnt · 12 Apr 2025'), findsOneWidget);
    expect(find.text('Hari pertama di rumah sakit.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a movie goes from its info to its cast without episodes', (
    tester,
  ) async {
    final harness = await _open(tester, dune);
    await _reach(tester, find.text('Shin Won-ho'));
    await _reach(tester, find.text('Oh Yi-young'));
    expect(find.text('Go Youn-jung'), findsOneWidget);
    expect(find.byType(EpisodeTile), findsNothing);
    await _reach(tester, find.text('Hospital Playlist'));
    await tester.tap(find.text('Hospital Playlist'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
    expect(harness.visits.single.extra, breakingBad);
  });
}
