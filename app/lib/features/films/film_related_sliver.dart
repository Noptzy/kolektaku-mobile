import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/media_grid.dart';
import 'film_cards.dart';

class FilmRelatedSliver extends StatelessWidget {
  const FilmRelatedSliver({
    super.key,
    required this.films,
    required this.onOpen,
  });

  final List<FilmCardDto> films;
  final ValueChanged<FilmRefDto> onOpen;

  @override
  Widget build(BuildContext context) {
    if (films.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(Spacing.xl),
          child: Text(
            'Belum ada judul terkait.',
            style: ShadTheme.of(context).textTheme.muted,
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.only(top: Spacing.lg),
      sliver: MediaGridSliver(
        cards: [for (final film in films) filmCard(film)],
        onTap: (card) => onOpen(filmRefOf(card.reference)!),
      ),
    );
  }
}
