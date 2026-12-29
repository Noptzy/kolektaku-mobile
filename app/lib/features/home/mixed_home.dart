import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/kind_names.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/hero_slide.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/top10_rail.dart';
import '../films/film_home.dart';
import '../films/home_films.dart';
import 'genre_grid.dart';
import 'home_actions.dart';
import 'home_mix.dart';
import 'home_sections.dart';
import 'resume_rail.dart';
import 'top10_section.dart';
import 'translated_hero.dart';

class MixedHome extends StatelessWidget {
  const MixedHome({
    super.key,
    required this.homes,
    required this.focus,
    required this.resume,
    required this.genres,
    required this.covers,
    required this.actions,
    this.heroAutoPlay,
  });

  final Map<TitleKind, HomeDto?> homes;
  final TitleKind focus;
  final List<ProgressDto> resume;
  final Map<MediaKindDto, List<GenreDto>> genres;
  final Map<MediaKindDto, Map<String, String>> covers;
  final HomeActions actions;
  final Duration? heroAutoPlay;

  List<MediaCardDto> _cards(TitleKind kind, String id) {
    final home = homes[kind];
    return home == null ? const [] : cardsOf(home, id);
  }

  List<MediaCardDto> _ranked(TitleKind kind) =>
      _cards(kind, kind == TitleKind.novel ? 'popular' : 'trending');

  Set<String> _alreadyShown(List<HeroEntry> hero) => {
    for (final item in hero) cardKey(item.kind, item.card),
    for (final kind in TitleKind.values) ...[
      for (final card in _ranked(kind).take(topTenCount)) cardKey(kind, card),
      for (final card in _cards(kind, 'latest')) cardKey(kind, card),
    ],
  };

  Widget _rail(
    TitleKind kind,
    String id, {
    bool fresh = false,
    Set<String> skip = const {},
  }) {
    final cards = [
      for (final card in _cards(kind, id))
        if (!skip.contains(cardKey(kind, card))) card,
    ];
    if (cards.isEmpty) return const SizedBox.shrink();
    return MediaRail(
      title: railTitle(kind, id),
      cards: cards,
      unitLabel: unitLabelFor(kind.media ?? MediaKindDto.anime),
      newOnly: fresh,
      onTap: (card) => actions.onOpen(kind, card),
    );
  }

  Widget _genres(MediaKindDto kind) {
    final home = homes[titleKindOf(kind)];
    if (home == null) return const SizedBox.shrink();
    return GenreGrid(
      genres: genres[kind] ?? const [],
      covers: covers[kind] ?? const {},
      home: home,
      onGenre: (genre) => actions.onGenre(kind, genre),
      onAll: () => actions.onAllGenres(kind),
    );
  }

  Widget _otherGenres(MediaKindDto kind) {
    if ((genres[kind] ?? const []).isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
      child: ShadButton.outline(
        onPressed: () => actions.onAllGenres(kind),
        child: Text('Jelajahi genre ${kindNoun(kind)}'),
      ),
    );
  }

  List<Widget> _films() => focus == TitleKind.film
      ? [
          _rail(focus, seriesShelf),
          _rail(focus, 'top_rated'),
          const HomeFilms(buttonOnly: true),
        ]
      : const [HomeFilms()];

  @override
  Widget build(BuildContext context) {
    final hero = mixHero(homes: homes, focus: focus);
    final order = homeOrder(focus);
    final media = focus.media;
    final others = [
      for (final kind in genres.keys)
        if (kind != media) kind,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.xl,
      children: [
        if (hero.isNotEmpty)
          TranslatedHeroCarousel(
            autoPlay: heroAutoPlay,
            slides: [
              for (final item in hero)
                HeroSlide.fromCard(
                  item.card,
                  actionLabel: actionLabelFor(item.kind),
                  label: item.label,
                ),
            ],
            onWatch: (index) =>
                actions.onOpen(hero[index].kind, hero[index].card),
          ),
        if (resume.isNotEmpty) ResumeRail(items: resume, actions: actions),
        Top10Section(
          cards: {for (final kind in order) kind: _ranked(kind)},
          onTap: actions.onOpen,
        ),
        _rail(focus, 'latest', fresh: media != null),
        ..._films(),
        if (media != null && genres.containsKey(media)) _genres(media),
        _rail(focus, 'seasonal', skip: _alreadyShown(hero)),
        for (final kind in others)
          _rail(titleKindOf(kind), 'latest', fresh: true),
        for (final kind in order) _rail(kind, 'popular'),
        for (final kind in others) _otherGenres(kind),
        const SizedBox(height: Spacing.xl),
      ],
    );
  }
}
