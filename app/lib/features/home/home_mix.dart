import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../films/film_home.dart';
import 'home_sections.dart';

typedef HeroEntry = ({TitleKind kind, MediaCardDto card, String label});
typedef HeroCategory = (String id, String label);

const heroCategories = [
  ('top_rated', 'Rating tertinggi minggu ini'),
  ('new_week', 'Terbaru minggu ini'),
  ('finished_week', 'Baru saja tamat minggu ini'),
  ('returning', 'Baru saja comeback'),
  ('trending', 'Sedang ramai minggu ini'),
];
const _filmCategories = [
  ('trending', 'Film sedang ramai'),
  (seriesShelf, 'Series sedang ramai'),
  ('top_rated', 'Film skor tertinggi'),
  ('latest', 'Film terbaru'),
];
const _novelSlides = 5;
const otherKindCategories = ['top_rated', 'new_week'];
const resumeLimit = 12;
const _order = [
  TitleKind.anime,
  TitleKind.film,
  TitleKind.manga,
  TitleKind.novel,
];

List<TitleKind> homeOrder(TitleKind focus) => [
  focus,
  for (final kind in _order)
    if (kind != focus) kind,
];

String heroLabelOf(String sectionId) {
  for (final (id, label) in heroCategories) {
    if (id == sectionId) return label;
  }
  return sectionId;
}

List<HeroCategory> _mainCategories(TitleKind kind) => switch (kind) {
  TitleKind.film => _filmCategories,
  TitleKind.novel => List.filled(_novelSlides, ('popular', 'Novel populer')),
  _ => heroCategories,
};

List<HeroCategory> _sideCategories(TitleKind kind) => switch (kind) {
  TitleKind.film => _filmCategories.take(1).toList(),
  TitleKind.novel => const [],
  _ => [
    for (final id in otherKindCategories)
      (id, '${titleKindLabel(kind)} · ${heroLabelOf(id)}'),
  ],
};

String cardKey(TitleKind kind, MediaCardDto card) =>
    '${kind.name}:${card.reference.id}:${card.reference.item}';

List<HeroEntry> _entries(
  TitleKind kind,
  HomeDto? home,
  List<HeroCategory> categories,
  Set<String> seen,
) {
  if (home == null) return const [];
  final found = <HeroEntry>[];
  for (final (id, label) in categories) {
    for (final card in cardsOf(home, id)) {
      if (!seen.add(cardKey(kind, card))) continue;
      found.add((kind: kind, card: card, label: label));
      break;
    }
  }
  return found;
}

List<HeroEntry> mixHero({
  required Map<TitleKind, HomeDto?> homes,
  required TitleKind focus,
}) {
  final seen = <String>{};
  final order = homeOrder(focus);
  final primary = _entries(focus, homes[focus], _mainCategories(focus), seen);
  if (primary.isNotEmpty) {
    return [
      ...primary,
      for (final kind in order.skip(1))
        ..._entries(kind, homes[kind], _sideCategories(kind), seen),
    ];
  }
  for (final kind in order.skip(1)) {
    final instead = _entries(kind, homes[kind], _mainCategories(kind), {});
    if (instead.isNotEmpty) return instead;
  }
  return const [];
}

List<ProgressDto> mergeResume(Iterable<List<ProgressDto>> groups) {
  final all = [for (final group in groups) ...group]
    ..sort((a, b) => b.updatedAtSecs.compareTo(a.updatedAtSecs));
  return all.take(resumeLimit).toList();
}

String railTitle(TitleKind kind, String sectionId) =>
    switch ((kind, sectionId)) {
      (TitleKind.anime, 'trending') => 'Top 10 anime',
      (TitleKind.anime, 'latest') => 'Episode baru',
      (TitleKind.anime, 'seasonal') => 'Anime musim ini',
      (TitleKind.anime, 'popular') => 'Anime populer',
      (TitleKind.manga, 'trending') => 'Top 10 komik',
      (TitleKind.manga, 'latest') => 'Chapter baru',
      (TitleKind.manga, 'seasonal') => 'Komik musim ini',
      (TitleKind.manga, 'popular') => 'Komik populer',
      (TitleKind.novel, 'popular') => 'Novel populer',
      (TitleKind.film, 'latest') => 'Film terbaru',
      (TitleKind.film, 'top_rated') => 'Film skor tertinggi',
      (TitleKind.film, seriesShelf) => 'Series sedang ramai',
      _ => sectionId,
    };

String actionLabelFor(TitleKind kind) => switch (kind) {
  TitleKind.anime || TitleKind.film => 'Tonton',
  TitleKind.manga || TitleKind.novel => 'Baca',
};
