import '../../src/rust/dto/film_detail.dart';

enum FilmTab { episodes, cast, info, related }

Map<FilmTab, String> filmTabs(FilmDetailDto detail) => {
  if (detail.seasons.isNotEmpty) FilmTab.episodes: 'Episode',
  FilmTab.cast: 'Pemeran',
  FilmTab.info: 'Info',
  FilmTab.related: 'Terkait',
};
