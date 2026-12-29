import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';

MediaRefDto filmReference(FilmRefDto film) => MediaRefDto(
  kind: MediaRefKind.source,
  id: BigInt.zero,
  source: 'film',
  item: '${film.kind.name}:${film.id}',
);

MediaCardDto filmCard(FilmCardDto film) => MediaCardDto(
  reference: filmReference(film.reference),
  title: film.title,
  coverUrl: film.posterUrl,
  score: film.score,
  year: film.year,
  latestLabel: film.year?.toString(),
  genres: const [],
  limited: false,
  sources: const [],
);

String filmSpotLabel(FilmTargetDto target) =>
    target.reference.kind == FilmKindDto.movie
    ? 'Film'
    : 'Musim ${target.season} · Ep ${target.episode}';

MediaCardDto waitingCard(FilmProgressDto progress) => MediaCardDto(
  reference: filmReference(progress.target.reference),
  title: progress.title,
  coverUrl: progress.posterUrl,
  latestLabel: filmSpotLabel(progress.target),
  genres: const [],
  limited: false,
  sources: const [],
);

double? filmShare(FilmProgressDto progress) {
  if (progress.lengthSecs <= 0) return null;
  return (progress.positionSecs / progress.lengthSecs).clamp(0.0, 1.0);
}
