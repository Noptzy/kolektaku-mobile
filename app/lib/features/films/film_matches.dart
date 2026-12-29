import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../data/gateways/film_gateway.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/films.dart';
import '../search/match_grid.dart';
import 'film_cards.dart';

const filmMatchLimit = 6;

Future<List<FilmCardDto>> _named(
  FilmGateway films,
  FilmKindDto kind,
  String text,
) async {
  try {
    final page = await films.browse(kind, FilmShelfDto.trending, text, 1);
    return page.cards.take(filmMatchLimit).toList();
  } on Object {
    return const [];
  }
}

final filmMatchesProvider = FutureProvider.autoDispose
    .family<List<FilmCardDto>, String>((ref, text) async {
      final films = ref.watch(filmGatewayProvider);
      final found = await Future.wait([
        for (final kind in FilmKindDto.values) _named(films, kind, text),
      ]);
      return [for (final cards in found) ...cards];
    });

class FilmMatches extends StatelessWidget {
  const FilmMatches({super.key, required this.films, required this.text});

  final List<FilmCardDto> films;
  final String text;

  @override
  Widget build(BuildContext context) {
    if (films.isEmpty) return const SizedBox.shrink();
    final byCard = {
      for (final film in films) filmReference(film.reference): film.reference,
    };
    return MatchGrid(
      key: const Key('film-matches'),
      title: 'Film & series',
      cards: [for (final film in films) filmCard(film)],
      onTap: (card) => context.push(Routes.film, extra: byCard[card.reference]),
      onSeeAll: () => context.push(Routes.films, extra: text),
    );
  }
}
