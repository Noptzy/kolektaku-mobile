import '../../src/rust/dto/films.dart';

enum FilmsStatus { loading, loaded, loadingMore, failed }

String shelfLabel(FilmShelfDto shelf) => switch (shelf) {
  FilmShelfDto.trending => 'Sedang ramai',
  FilmShelfDto.popular => 'Populer',
  FilmShelfDto.topRated => 'Skor tertinggi',
  FilmShelfDto.newest => 'Terbaru',
};

class FilmsState {
  const FilmsState({
    this.kind = FilmKindDto.movie,
    this.shelf = FilmShelfDto.trending,
    this.query = '',
    this.films = const [],
    this.page = 0,
    this.hasNext = false,
    this.status = FilmsStatus.loading,
    this.error,
  });

  final FilmKindDto kind;
  final FilmShelfDto shelf;
  final String query;
  final List<FilmCardDto> films;
  final int page;
  final bool hasNext;
  final FilmsStatus status;
  final Object? error;

  FilmsState asking({FilmKindDto? kind, FilmShelfDto? shelf, String? query}) =>
      FilmsState(
        kind: kind ?? this.kind,
        shelf: shelf ?? this.shelf,
        query: query ?? this.query,
      );

  FilmsState withStatus(FilmsStatus status, {Object? error}) => FilmsState(
    kind: kind,
    shelf: shelf,
    query: query,
    films: films,
    page: page,
    hasNext: hasNext,
    status: status,
    error: error,
  );

  FilmsState withPage(FilmPageDto result, int page) {
    final known = {for (final film in films) film.reference};
    return FilmsState(
      kind: kind,
      shelf: shelf,
      query: query,
      films: [
        ...films,
        for (final film in result.cards)
          if (known.add(film.reference)) film,
      ],
      page: page,
      hasNext: result.hasNext,
      status: FilmsStatus.loaded,
    );
  }
}
