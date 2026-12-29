import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/media_rail.dart';
import '../home/home_first_paint.dart';
import 'film_cards.dart';

final homeFilmsProvider = FutureProvider<List<FilmCardDto>>((ref) async {
  if (!ref.watch(homeFirstPaintProvider)) return const [];
  final page = await ref
      .watch(filmGatewayProvider)
      .browse(FilmKindDto.movie, FilmShelfDto.trending, '', 1);
  return page.cards;
});

class HomeFilms extends ConsumerWidget {
  const HomeFilms({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final films = ref.watch(homeFilmsProvider).value ?? const [];
    Future<void> openAll() async {
      await context.push(Routes.films);
      if (films.isEmpty) ref.invalidate(homeFilmsProvider);
    }

    if (films.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
        child: ShadButton.outline(
          key: const Key('open-films'),
          onPressed: openAll,
          leading: const Icon(LucideIcons.clapperboard, size: 16),
          child: const Flexible(
            child: Text(
              'Jelajahi film & series',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      );
    }
    final byCard = {
      for (final film in films) filmReference(film.reference): film.reference,
    };
    return MediaRail(
      title: 'Film sedang ramai',
      cards: [for (final film in films) filmCard(film)],
      onTap: (card) => context.push(Routes.film, extra: byCard[card.reference]),
      trailing: ShadButton.ghost(
        key: const Key('open-films'),
        onPressed: openAll,
        size: ShadButtonSize.sm,
        child: const Text('Lihat semua'),
      ),
    );
  }
}
