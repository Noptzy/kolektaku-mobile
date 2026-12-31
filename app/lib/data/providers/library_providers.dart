import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/films/film_cards.dart';
import '../../src/rust/dto/highlight.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import 'gateway_providers.dart';

typedef SavedKey = ({MediaKindDto kind, MediaRefDto reference});

final savedProvider = FutureProvider.autoDispose.family<bool, SavedKey>(
  (ref, title) =>
      ref.watch(libraryGatewayProvider).isFavorite(title.kind, title.reference),
);

final recentSearchesProvider =
    FutureProvider.family<List<String>, MediaKindDto>(
      (ref, kind) => ref.watch(libraryGatewayProvider).searches(kind),
    );

final savedTitlesProvider =
    FutureProvider.family<List<FavoriteDto>, MediaKindDto>(
      (ref, kind) => ref.watch(libraryGatewayProvider).favorites(kind),
    );

final favoritesProvider =
    FutureProvider.family<List<FavoriteDto>, MediaKindDto>((ref, kind) async {
      final saved = await ref.watch(savedTitlesProvider(kind).future);
      return [
        for (final title in saved)
          if (filmRefOf(title.reference) == null) title,
      ];
    });

final favoriteFilmsProvider = FutureProvider<List<FavoriteDto>>((ref) async {
  final saved = await ref.watch(savedTitlesProvider(MediaKindDto.anime).future);
  return [
    for (final title in saved)
      if (filmRefOf(title.reference) != null) title,
  ];
});

final historyProvider = FutureProvider.family<List<ProgressDto>, MediaKindDto>(
  (ref, kind) => ref.watch(libraryGatewayProvider).history(kind),
);

final highlightsProvider = FutureProvider<List<HighlightDto>>(
  (ref) => ref.watch(highlightGatewayProvider).all(),
);
