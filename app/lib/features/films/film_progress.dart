import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../watch/watch_request.dart';
import 'film_cards.dart';

ProgressDto filmAsProgress(FilmProgressDto film) {
  final target = film.target;
  final title = filmReference(target.reference);
  return ProgressDto(
    reference: MediaRefDto(
      kind: title.kind,
      id: title.id,
      source: title.source,
      item: '${title.item}:${target.season}',
    ),
    kind: MediaKindDto.anime,
    unitNumber: target.episode.toDouble(),
    title: film.title,
    coverUrl: film.posterUrl,
    position: film.positionSecs,
    length: film.lengthSecs,
    updatedAtSecs: film.updatedAtSecs,
    completed: film.finished,
  );
}

FilmTargetDto? filmTargetIn(ProgressDto progress) =>
    filmTargetOf(progress.reference, progress.unitNumber);

FilmTargetDto? filmTargetOf(MediaRefDto reference, double unit) {
  final film = filmRefOf(reference);
  if (film == null) return null;
  final season = reference.item.split(':').elementAtOrNull(2);
  return FilmTargetDto(
    reference: film,
    season: int.tryParse(season ?? '') ?? 0,
    episode: unit.round(),
  );
}

FilmProgressDto filmFromProgress(ProgressDto progress, FilmTargetDto target) =>
    FilmProgressDto(
      target: target,
      title: progress.title,
      posterUrl: progress.coverUrl,
      positionSecs: progress.position,
      lengthSecs: progress.length,
      finished: progress.completed,
      updatedAtSecs: progress.updatedAtSecs,
    );

WatchRequest filmWatchRequest(
  FilmTargetDto target, {
  required String title,
  String? coverUrl,
  String? synopsis,
  Duration? startAt,
}) {
  final movie = target.reference.kind == FilmKindDto.movie;
  return WatchRequest(
    reference: filmReference(target.reference),
    kind: MediaKindDto.anime,
    title: title,
    episode: movie ? 1 : target.episode.toDouble(),
    coverUrl: coverUrl,
    synopsis: synopsis,
    startAt: startAt,
    film: (reference: target.reference, season: target.season),
  );
}
