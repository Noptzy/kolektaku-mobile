import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/film_facts.dart';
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

const _notYet = FilmPlan(label: 'Belum tayang');

bool _isMade(FilmDetailDto detail) => switch (detail.facts.status) {
  FilmStatusDto.planned || FilmStatusDto.inProduction => false,
  _ => true,
};

FilmPlan planFilm(FilmDetailDto detail, List<FilmProgressDto> watched) {
  final reference = detail.card.reference;
  final last = watched.firstOrNull;
  if (last == null && !_isMade(detail)) return _notYet;
  if (reference.kind == FilmKindDto.movie) {
    final target = _episode(reference, 0, 0);
    final started = last != null && !last.finished;
    return FilmPlan(
      label: started ? 'Lanjut menonton' : 'Tonton',
      target: target,
    );
  }
  final first = detail.seasons.firstOrNull;
  if (first == null) return _notYet;
  if (last == null) {
    return FilmPlan(
      label: 'Tonton',
      target: _episode(reference, first.number, 1),
    );
  }
  final target = last.finished
      ? _after(last.target, detail.seasons) ?? last.target
      : last.target;
  return FilmPlan(label: 'Lanjut episode ${target.episode}', target: target);
}
