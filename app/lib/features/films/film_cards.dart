import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';

const filmRefSource = 'film';
const _formats = {FilmKindDto.movie: 'MOVIE', FilmKindDto.series: 'SERIES'};

String filmFormat(FilmRefDto film) => _formats[film.kind]!;

MediaRefDto filmReference(FilmRefDto film) => MediaRefDto(
  kind: MediaRefKind.source,
  id: BigInt.zero,
  source: filmRefSource,
  item: '${film.kind.name}:${film.id}',
);

FilmRefDto? filmRefOf(MediaRefDto reference) {
  if (reference.source != filmRefSource) return null;
  final parts = reference.item.split(':');
  final id = int.tryParse(parts.elementAtOrNull(1) ?? '');
  final kind = FilmKindDto.values.asNameMap()[parts.first];
  return id == null || kind == null ? null : FilmRefDto(kind: kind, id: id);
}

MediaCardDto filmCard(FilmCardDto film) => MediaCardDto(
  reference: filmReference(film.reference),
  title: film.title,
  coverUrl: film.posterUrl,
  coverHdUrl: film.posterHdUrl,
  synopsis: film.overview,
  bannerUrl: film.backdropUrl,
  score: film.score,
  year: film.year,
  format: filmFormat(film.reference),
  genres: film.genres,
  limited: false,
  sources: const [],
);

String filmSpotLabel(FilmTargetDto target) =>
    target.reference.kind == FilmKindDto.movie
    ? 'Film'
    : 'Musim ${target.season} · Ep ${target.episode}';
