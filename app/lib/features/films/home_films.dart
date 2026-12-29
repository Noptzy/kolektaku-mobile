import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/cards.dart';
import '../../widgets/media_rail.dart';
import '../home/home_sections.dart';
import 'film_cards.dart';
import 'film_home.dart';

class HomeFilms extends ConsumerWidget {
  const HomeFilms({super.key, this.buttonOnly = false});

  final bool buttonOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final home = ref.watch(filmHomeProvider).value;
    final films = home == null || buttonOnly
        ? const <MediaCardDto>[]
        : cardsOf(home, 'trending');
    Future<void> openAll() async {
      await context.push(Routes.films);
      if (films.isEmpty && !buttonOnly) ref.invalidate(filmHomeProvider);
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
    return MediaRail(
      title: 'Film sedang ramai',
      cards: films,
      onTap: (card) =>
          context.push(Routes.film, extra: filmRefOf(card.reference)),
      trailing: ShadButton.ghost(
        key: const Key('open-films'),
        onPressed: openAll,
        size: ShadButtonSize.sm,
        child: const Text('Lihat semua'),
      ),
    );
  }
}
