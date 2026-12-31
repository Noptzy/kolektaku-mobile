import '../../src/rust/api/art.dart' as api;
import '../../src/rust/dto/art.dart';
import '../../src/rust/dto/films.dart';

abstract interface class ArtGateway {
  Future<TitleArtDto> ofAnime(BigInt id);

  Future<TitleArtDto> ofFilm(FilmRefDto reference);
}

class BridgeArtGateway implements ArtGateway {
  const BridgeArtGateway();

  @override
  Future<TitleArtDto> ofAnime(BigInt id) => api.artOfAnime(id: id);

  @override
  Future<TitleArtDto> ofFilm(FilmRefDto reference) =>
      api.artOfFilm(reference: reference);
}
