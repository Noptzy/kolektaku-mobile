import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/country_names.dart';
import 'package:kolektaku/core/dates.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/films/film_detail_screen.dart';
import 'package:kolektaku/features/films/film_info.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/film_facts.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';

const _running = FilmFactsDto(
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

Future<void> _tab(WidgetTester tester, String label) async {
  await tester.ensureVisible(find.text(label));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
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
        MapEntry(row.$1, row.$2),
    ]);
    expect(rows['Status'], 'Masih berlanjut');
    expect(rows['Tayang berikutnya'], 'Musim 1 episode 5, 2 Mei 2025');
    expect(rows['Kreator'], 'Shin Won-ho');
    expect(rows['Negara'], 'Korea Selatan');
    expect(rows['Bahasa asli'], 'Korea');
    expect(rows['Durasi'], '1 jam 20 menit');
    expect(rows.containsKey('Selesai'), isFalse);
  });

  test('a movie names its director and unknown facts are left out', () {
    const facts = FilmFactsDto(
      status: FilmStatusDto.released,
      makers: ['Denis Villeneuve'],
      networks: [],
      studios: [],
      countries: [],
    );
    final labels = [
      for (final row in filmInfoRows(_detail(dune, facts))) row.$1,
    ];
    expect(labels, ['Format', 'Status', 'Durasi', 'Sutradara', 'Skor']);
  });

  testWidgets('episodes tell their length, date, and story', (tester) async {
    await _open(tester, breakingBad);
    expect(
      find.text('Berikutnya: Musim 1 episode 5, 2 Mei 2025'),
      findsOneWidget,
    );
    await _reach(tester, find.text('Hari pertama di rumah sakit.'));
    expect(
      find.text('Episode 1 · 1 jam 20 menit · 12 Apr 2025'),
      findsOneWidget,
    );
    expect(find.text('Hari pertama di rumah sakit.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a movie starts at its cast and has no episodes', (tester) async {
    final harness = await _open(tester, dune);
    expect(find.text('Episode'), findsNothing);
    expect(find.text('sebagai Oh Yi-young'), findsOneWidget);
    await _tab(tester, 'Info');
    await _reach(tester, find.text('Shin Won-ho'));
    await _tab(tester, 'Terkait');
    await _reach(tester, find.text('Hospital Playlist'));
    await tester.tap(find.text('Hospital Playlist'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
    expect(harness.visits.single.extra, breakingBad);
  });
}
