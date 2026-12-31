import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/gateways/film_gateway.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/films.dart';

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
