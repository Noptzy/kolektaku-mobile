import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../data/providers/home_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/library.dart';
import '../films/film_providers.dart';

typedef Gathered<T> = ({List<T> items, bool loading, bool failed});

Gathered<T> gather<T>(List<AsyncValue<List<T>>> parts) => (
  items: [for (final part in parts) ...?part.value],
  loading: parts.any((part) => part.isLoading && !part.hasValue),
  failed: parts.any((part) => part.hasError && !part.hasValue),
);

List<TitleKind> kindsIn(TitleKind? kind) =>
    kind == null ? TitleKind.values : [kind];

final gatheredWaitingProvider =
    Provider.family<Gathered<ProgressDto>, TitleKind?>(
      (ref, kind) => gather([
        for (final one in kindsIn(kind))
          one.media == null
              ? AsyncData(ref.watch(continueFilmsProvider))
              : ref.watch(continueProvider(one.media!)),
      ]),
    );

final gatheredFavoritesProvider =
    Provider.family<Gathered<FavoriteDto>, TitleKind?>(
      (ref, kind) => gather([
        for (final one in kindsIn(kind))
          if (one.media != null) ref.watch(favoritesProvider(one.media!)),
      ]),
    );

final gatheredHistoryProvider =
    Provider.family<Gathered<ProgressDto>, TitleKind?>(
      (ref, kind) => gather([
        for (final one in kindsIn(kind))
          one.media == null
              ? ref.watch(filmHistoryProvider)
              : ref.watch(historyProvider(one.media!)),
      ]),
    );
