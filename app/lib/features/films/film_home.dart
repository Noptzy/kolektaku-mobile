import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gateways/film_gateway.dart';
import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/settings.dart';
import '../home/home_first_paint.dart';
import 'film_cards.dart';

typedef _Shelf = ({String id, FilmKindDto kind, FilmShelfDto shelf});

const seriesShelf = 'series';
const _nothing = HomeDto(sections: [], notices: []);

const List<_Shelf> _always = [
  (id: 'trending', kind: FilmKindDto.movie, shelf: FilmShelfDto.trending),
  (id: seriesShelf, kind: FilmKindDto.series, shelf: FilmShelfDto.trending),
];

const List<_Shelf> _whenMain = [
  (id: 'latest', kind: FilmKindDto.movie, shelf: FilmShelfDto.newest),
  (id: 'top_rated', kind: FilmKindDto.movie, shelf: FilmShelfDto.topRated),
];

Future<HomeSectionDto> _section(FilmGateway films, _Shelf wanted) async {
  try {
    final page = await films.browse(wanted.kind, wanted.shelf, '', 1);
    final cards = [for (final film in page.cards) filmCard(film)];
    return HomeSectionDto(id: wanted.id, cards: cards);
  } on Object {
    return HomeSectionDto(id: wanted.id, cards: const []);
  }
}

final filmHomeProvider = FutureProvider<HomeDto>((ref) async {
  final main = ref.watch(
    currentSettingsProvider.select(
      (settings) => settings.homeFocus == HomeFocusDto.film,
    ),
  );
  if (!main && !ref.watch(homeFirstPaintProvider)) return _nothing;
  final films = ref.watch(filmGatewayProvider);
  final sections = await Future.wait([
    for (final shelf in [..._always, if (main) ..._whenMain])
      _section(films, shelf),
  ]);
  return HomeDto(sections: sections, notices: const []);
});
