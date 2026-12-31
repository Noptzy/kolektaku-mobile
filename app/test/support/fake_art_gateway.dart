import 'package:kolektaku/data/gateways/art_gateway.dart';
import 'package:kolektaku/data/providers/art_providers.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

class FakeArtGateway implements ArtGateway {
  final Map<int, TitleArtDto> anime = {};
  final Map<FilmRefDto, TitleArtDto> films = {};
  final List<Object> asked = [];
  Object? failure;

  @override
  Future<TitleArtDto> ofAnime(BigInt id) async {
    asked.add(id.toInt());
    if (failure case final failure?) throw failure;
    return anime[id.toInt()] ?? noArt;
  }

  @override
  Future<TitleArtDto> ofFilm(FilmRefDto reference) async {
    asked.add(reference);
    if (failure case final failure?) throw failure;
    return films[reference] ?? noArt;
  }
}
