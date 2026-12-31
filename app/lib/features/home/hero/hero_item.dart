import '../../../core/genre_names.dart';
import '../../../core/title_kind.dart';
import '../../../data/providers/library_providers.dart';
import '../../../src/rust/dto/cards.dart';
import '../../../src/rust/dto/films.dart';
import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/media.dart';
import '../../detail/page/title_tools.dart' show moreLabel;
import '../../detail/release_note.dart';
import '../../films/film_cards.dart';
import '../../films/film_home.dart';
import '../home_mix.dart';
import '../home_sections.dart';

const heroCount = 8;

class HeroItem {
  const HeroItem({
    required this.kind,
    required this.card,
    required this.place,
    this.progress,
  });

  final TitleKind kind;
  final MediaCardDto card;
  final String place;
  final ProgressDto? progress;

  bool get isBook => kind == TitleKind.manga || kind == TitleKind.novel;

  bool get hasArt => !isBook;

  bool get waits => progress == null && isUnreleased(card.status);

  SavedKey get saved =>
      (kind: kind.media ?? MediaKindDto.anime, reference: card.reference);

  String get facts => [
    if (card.year case final year?) '$year',
    ?card.format,
    if (card.genres.firstOrNull case final genre?) genreLabel(genre),
  ].join(' · ');

  String get action {
    if (waits) return moreLabel;
    final started = progress;
    if (started == null) return isBook ? 'Mulai baca' : 'Mulai nonton';
    final film = filmRefOf(card.reference);
    if (film?.kind == FilmKindDto.movie) return 'Lanjut menonton';
    final unit = isBook ? 'chapter' : 'episode';
    return 'Lanjut $unit ${unitNumberText(started.unitNumber)}';
  }
}

String unitNumberText(double number) =>
    number == number.roundToDouble() ? '${number.round()}' : '$number';

int _placeIn(HomeDto? home, String section, MediaCardDto card) => home == null
    ? 0
    : cardsOf(
            home,
            section,
          ).indexWhere((one) => one.reference == card.reference) +
          1;

String heroPlace(HeroEntry entry, HomeDto? home) {
  final name = titleKindLabel(entry.kind).toLowerCase();
  final boards = entry.kind == TitleKind.film
      ? [
          ('trending', 'film sedang ramai'),
          (seriesShelf, 'series sedang ramai'),
        ]
      : [
          ('popular', '$name paling populer'),
          ('trending', '$name sedang ramai'),
        ];
  for (final (section, board) in boards) {
    final place = _placeIn(home, section, entry.card);
    if (place > 0) return 'Nomor $place di $board';
  }
  return entry.label;
}

bool _sameTitle(ProgressDto progress, MediaCardDto card) {
  final film = filmRefOf(card.reference);
  return film == null
      ? progress.reference == card.reference
      : filmRefOf(progress.reference) == film;
}

List<HeroItem> heroItems({
  required Map<TitleKind, HomeDto?> homes,
  required TitleKind focus,
  required List<ProgressDto> started,
}) => [
  for (final entry in mixHero(homes: homes, focus: focus).take(heroCount))
    HeroItem(
      kind: entry.kind,
      card: entry.card,
      place: heroPlace(entry, homes[entry.kind]),
      progress: started.where((one) => _sameTitle(one, entry.card)).firstOrNull,
    ),
];
