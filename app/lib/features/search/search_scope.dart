import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';

enum SearchScope {
  all('Semua', media: MediaKindDto.anime),
  anime('Anime', media: MediaKindDto.anime),
  film('Film', films: FilmKindDto.movie),
  series('Series', films: FilmKindDto.series),
  manga('Komik', media: MediaKindDto.manga),
  novel('Novel', media: MediaKindDto.novel);

  const SearchScope(this.label, {this.media, this.films});

  final String label;
  final MediaKindDto? media;
  final FilmKindDto? films;

  String get browseTitle =>
      this == all ? 'Banyak dicari' : 'Jelajahi ${label.toLowerCase()}';
}

SearchScope seedScope(MediaKindDto kind) => switch (kind) {
  MediaKindDto.anime => SearchScope.all,
  MediaKindDto.manga => SearchScope.manga,
  MediaKindDto.novel => SearchScope.novel,
};
