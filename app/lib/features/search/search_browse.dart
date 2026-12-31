import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../data/providers/home_providers.dart';
import '../../src/rust/dto/cards.dart';
import '../films/film_home.dart';
import 'found_title.dart';

typedef Browse = ({List<FoundTitle> titles, bool loading, Object? error});

FutureProvider<HomeDto> _homeOf(TitleKind kind) {
  final media = kind.media;
  return media == null ? filmHomeProvider : homeProvider(media);
}

List<TitleKind> _kinds(TitleKind? only) => only == null ? browseKinds : [only];

final searchBrowseProvider = Provider.autoDispose.family<Browse, TitleKind?>((
  ref,
  only,
) {
  final asked = {
    for (final kind in _kinds(only)) kind: ref.watch(_homeOf(kind)),
  };
  final homes = {
    for (final MapEntry(key: kind, value: home) in asked.entries)
      kind: ?home.value,
  };
  final titles = only == null
      ? browseEverything(homes)
      : [for (final home in homes.values) ...browseOf(only, home)];
  return (
    titles: titles,
    loading: asked.values.any((home) => home.isLoading && !home.hasValue),
    error: asked.values.map((home) => home.error).nonNulls.firstOrNull,
  );
});

void retryBrowse(WidgetRef ref, TitleKind? only) {
  for (final kind in _kinds(only)) {
    ref.invalidate(_homeOf(kind));
  }
}
