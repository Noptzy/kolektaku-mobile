import 'package:kolektaku/src/rust/dto/films.dart';

import 'fake_film_gateway.dart';

class SampleFilms extends FakeFilmGateway {
  SampleFilms(this.shelves);

  final Map<FilmKindDto, List<FilmCardDto>> shelves;

  @override
  Future<FilmPageDto> browse(
    FilmKindDto kind,
    FilmShelfDto shelf,
    String query,
    int page,
  ) async => FilmPageDto(cards: shelves[kind] ?? const [], hasNext: false);
}
