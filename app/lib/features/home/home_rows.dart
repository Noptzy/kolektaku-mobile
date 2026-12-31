import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../films/film_home.dart';
import '../search/search_scope.dart';
import 'home_mix.dart';
import 'home_sections.dart';

const rankedCount = 9;
const _named = {
  'trending': 'sedang ramai',
  'popular': 'paling populer',
  seriesShelf: 'sedang ramai',
};

typedef HomeRow = ({
  String title,
  TitleKind kind,
  SearchScope scope,
  List<MediaCardDto> cards,
});
typedef RankedCard = ({TitleKind kind, MediaCardDto card});
typedef _Wanted = ({
  String name,
  TitleKind kind,
  SearchScope scope,
  List<String> sections,
});

const List<_Wanted> _wanted = [
  (
    name: 'Anime',
    kind: TitleKind.anime,
    scope: SearchScope.anime,
    sections: ['trending', 'popular'],
  ),
  (
    name: 'Film',
    kind: TitleKind.film,
    scope: SearchScope.film,
    sections: ['trending'],
  ),
  (
    name: 'Series',
    kind: TitleKind.film,
    scope: SearchScope.series,
    sections: [seriesShelf],
  ),
  (
    name: 'Komik',
    kind: TitleKind.manga,
    scope: SearchScope.manga,
    sections: ['popular', 'trending'],
  ),
  (
    name: 'Novel',
    kind: TitleKind.novel,
    scope: SearchScope.novel,
    sections: ['trending', 'popular'],
  ),
];

HomeRow? _rowOf(_Wanted wanted, HomeDto? home) {
  if (home == null) return null;
  for (final section in wanted.sections) {
    final cards = cardsOf(home, section);
    if (cards.isEmpty) continue;
    final title = '${wanted.name} ${_named[section]}';
    return (title: title, kind: wanted.kind, scope: wanted.scope, cards: cards);
  }
  return null;
}

List<HomeRow> homeRows({
  required Map<TitleKind, HomeDto?> homes,
  required TitleKind focus,
}) => [
  for (final wanted in [
    ..._wanted.where((one) => one.kind == focus),
    ..._wanted.where((one) => one.kind != focus),
  ])
    ?_rowOf(wanted, homes[wanted.kind]),
];

List<RankedCard> bestRanked(Map<TitleKind, HomeDto?> homes) {
  final seen = <String>{};
  final scored = <RankedCard>[
    for (final MapEntry(key: kind, value: home) in homes.entries)
      for (final section in home?.sections ?? const <HomeSectionDto>[])
        for (final card in section.cards)
          if ((card.score ?? 0) > 0 && seen.add(cardKey(kind, card)))
            (kind: kind, card: card),
  ];
  final places = {for (final (index, one) in scored.indexed) one: index};
  scored.sort((one, two) {
    final order = two.card.score!.compareTo(one.card.score!);
    return order != 0 ? order : places[one]!.compareTo(places[two]!);
  });
  return scored.take(rankedCount).toList();
}
