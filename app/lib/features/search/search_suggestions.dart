import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../data/providers/home_providers.dart';
import '../films/film_home.dart';
import '../home/home_sections.dart';

const _perKind = 5;
const _mixed = 8;

List<String> takeTurns(List<List<String>> lists, int most) {
  final turns = <String>{};
  final longest = lists.fold(
    0,
    (most, list) => list.length > most ? list.length : most,
  );
  for (var turn = 0; turn < longest; turn++) {
    for (final list in lists) {
      if (turn < list.length) turns.add(list[turn]);
    }
  }
  return turns.take(most).toList();
}

final kindSuggestionsProvider = Provider.family<List<String>, TitleKind>((
  ref,
  kind,
) {
  final media = kind.media;
  final home = media == null
      ? ref.watch(filmHomeProvider).value
      : ref.watch(homeProvider(media)).value;
  if (home == null) return const [];
  final shelf = kind == TitleKind.novel ? 'popular' : 'trending';
  return [for (final card in cardsOf(home, shelf).take(_perKind)) card.title];
});

final mixedSuggestionsProvider = Provider<List<String>>(
  (ref) => takeTurns([
    for (final kind in const [
      TitleKind.anime,
      TitleKind.film,
      TitleKind.manga,
      TitleKind.novel,
    ])
      ref.watch(kindSuggestionsProvider(kind)),
  ], _mixed),
);
