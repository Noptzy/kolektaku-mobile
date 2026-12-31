import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../home/home_mix.dart';
import '../home/home_sections.dart';

typedef FoundTitle = ({TitleKind kind, MediaCardDto card});

const browseCount = 24;
const browseKinds = [
  TitleKind.anime,
  TitleKind.film,
  TitleKind.manga,
  TitleKind.novel,
];

List<FoundTitle> titlesOf(TitleKind kind, Iterable<MediaCardDto> cards) => [
  for (final card in cards) (kind: kind, card: card),
];

List<FoundTitle> _once(Iterable<FoundTitle> titles) {
  final seen = <String>{};
  return [
    for (final title in titles)
      if (seen.add(cardKey(title.kind, title.card))) title,
  ];
}

List<FoundTitle> inTurns(List<List<FoundTitle>> lists) {
  final longest = lists.fold(
    0,
    (most, list) => list.length > most ? list.length : most,
  );
  return _once([
    for (var turn = 0; turn < longest; turn++)
      for (final list in lists)
        if (turn < list.length) list[turn],
  ]);
}

List<FoundTitle> browseOf(TitleKind kind, HomeDto home) => _once([
  for (final section in home.sections) ...titlesOf(kind, section.cards),
]);

List<List<FoundTitle>> _bestLists(TitleKind kind, HomeDto home) {
  if (kind == TitleKind.film) {
    return [for (final section in home.sections) titlesOf(kind, section.cards)];
  }
  final popular = cardsOf(home, 'popular');
  if (popular.isNotEmpty) return [titlesOf(kind, popular)];
  final filled = home.sections.where((one) => one.cards.isNotEmpty);
  return [for (final section in filled.take(1)) titlesOf(kind, section.cards)];
}

List<FoundTitle> browseEverything(Map<TitleKind, HomeDto> homes) => inTurns([
  for (final kind in browseKinds)
    if (homes[kind] case final home?) ..._bestLists(kind, home),
]).take(browseCount).toList();
