import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';

class FilmPlan {
  const FilmPlan({required this.label, this.target});

  final String label;
  final FilmTargetDto? target;
}

FilmTargetDto _episode(FilmRefDto reference, int season, int episode) =>
    FilmTargetDto(reference: reference, season: season, episode: episode);

FilmTargetDto? _after(FilmTargetDto watched, List<FilmSeasonDto> seasons) {
  for (final season in seasons) {
    if (season.number == watched.season &&
        watched.episode < season.episodeCount) {
      return _episode(watched.reference, season.number, watched.episode + 1);
    }
    if (season.number > watched.season) {
      return _episode(watched.reference, season.number, 1);
    }
  }
  return null;
}

FilmPlan planFilm(FilmDetailDto detail, List<FilmProgressDto> watched) {
  final reference = detail.card.reference;
  final last = watched.firstOrNull;
  if (reference.kind == FilmKindDto.movie) {
    final target = _episode(reference, 0, 0);
    final started = last != null && !last.finished;
    return FilmPlan(
      label: started ? 'Lanjut menonton' : 'Tonton film',
      target: target,
    );
  }
  final first = detail.seasons.firstOrNull;
  if (first == null) return const FilmPlan(label: 'Belum tayang');
  if (last == null) {
    return FilmPlan(
      label: 'Tonton episode 1',
      target: _episode(reference, first.number, 1),
    );
  }
  final target = last.finished
      ? _after(last.target, detail.seasons) ?? last.target
      : last.target;
  return FilmPlan(
    label: 'Lanjut musim ${target.season} ep ${target.episode}',
    target: target,
  );
}
