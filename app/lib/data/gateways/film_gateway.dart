import '../../src/rust/api/films.dart' as api;
import '../../src/rust/dto/embed.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';

abstract interface class FilmGateway {
  Future<FilmPageDto> browse(
    FilmKindDto kind,
    FilmShelfDto shelf,
    String query,
    int page,
  );

  Future<FilmDetailDto> detail(FilmRefDto reference);

  Future<List<FilmEpisodeDto>> episodes(int series, int season);

  Future<EmbedPlaybackDto> open(FilmTargetDto target, int attempt);

  Future<void> saveProgress(FilmProgressDto progress);

  Future<List<FilmProgressDto>> progressOf(FilmRefDto reference);

  Future<List<FilmProgressDto>> waiting();

  Future<void> forget(FilmRefDto reference);

  Future<List<FilmProgressDto>> history();

  Future<void> remove(FilmTargetDto target);

  Future<void> clearHistory();
}

class BridgeFilmGateway implements FilmGateway {
  const BridgeFilmGateway();

  @override
  Future<FilmPageDto> browse(
    FilmKindDto kind,
    FilmShelfDto shelf,
    String query,
    int page,
  ) => api.filmsBrowse(kind: kind, shelf: shelf, query: query, page: page);

  @override
  Future<FilmDetailDto> detail(FilmRefDto reference) =>
      api.filmsDetail(reference: reference);

  @override
  Future<List<FilmEpisodeDto>> episodes(int series, int season) =>
      api.filmsEpisodes(series: series, season: season);

  @override
  Future<EmbedPlaybackDto> open(FilmTargetDto target, int attempt) =>
      api.filmsOpen(target: target, attempt: attempt);

  @override
  Future<void> saveProgress(FilmProgressDto progress) =>
      api.filmsSaveProgress(progress: progress);

  @override
  Future<List<FilmProgressDto>> progressOf(FilmRefDto reference) =>
      api.filmsProgressOf(reference: reference);

  @override
  Future<List<FilmProgressDto>> waiting() => api.filmsWaiting();

  @override
  Future<void> forget(FilmRefDto reference) =>
      api.filmsForget(reference: reference);

  @override
  Future<List<FilmProgressDto>> history() => api.filmsHistory();

  @override
  Future<void> remove(FilmTargetDto target) => api.filmsRemove(target: target);

  @override
  Future<void> clearHistory() => api.filmsClearHistory();
}
