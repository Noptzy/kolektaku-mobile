import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_detail_screen.dart';
import 'package:kolektaku/features/films/films_screen.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';

import '../support/fake_film_gateway.dart';
import 'audit_harness.dart';

const _long =
    'Tensei shitara Slime Datta Ken Gaiden: Tempest no Kyoudai to Sekai no '
    'Hate de Hajimaru Mono Gatari yang Judulnya Sangat Panjang Sekali';

void main() {
  testWidgets('the list of films with something to go on with', (tester) async {
    await auditScreen(
      tester,
      name: 'film',
      screen: () => const FilmsScreen(),
      prepare: (harness) => harness.films
        ..cards = [filmNamed(_long, dune), filmNamed('Dune', breakingBad)]
        ..watched = [watchedFilm(breakingBad, season: 1, episode: 2)],
    );
  });

  testWidgets('detail of a series with a long season name', (tester) async {
    await auditScreen(
      tester,
      name: 'detail series',
      screen: () => const FilmDetailScreen(film: breakingBad),
      prepare: (harness) => harness.films
        ..seasons = const [
          FilmSeasonDto(number: 1, name: _long, episodeCount: 2),
          FilmSeasonDto(number: 2, name: '', episodeCount: 2),
        ]
        ..episodeList = const [
          FilmEpisodeDto(number: 1, title: _long),
          FilmEpisodeDto(number: 2),
        ],
    );
  });
}
