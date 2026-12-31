import '../core/genre_names.dart';
import '../src/rust/dto/films.dart';
import '../src/rust/dto/media.dart';
import 'near_tile.dart';

const _genresShown = 2;

String nearFacts(int? year, List<String> genres) => [
  ?year?.toString(),
  for (final genre in genres.take(_genresShown)) genreLabel(genre),
].join(' · ');

NearTitle nearSummary(
  MediaSummaryDto one, {
  required void Function(MediaSummaryDto) onTap,
}) => (
  title: one.titleRomaji,
  pictureUrl: one.bannerUrl ?? one.coverHdUrl ?? one.coverUrl,
  facts: nearFacts(one.year, one.genres),
  score: one.score,
  onTap: () => onTap(one),
);

NearTitle nearFilm(
  FilmCardDto one, {
  required void Function(FilmCardDto) onTap,
}) => (
  title: one.title,
  pictureUrl: one.backdropUrl ?? one.posterHdUrl ?? one.posterUrl,
  facts: nearFacts(one.year, one.genres),
  score: one.score,
  onTap: () => onTap(one),
);
