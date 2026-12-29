import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/routes.dart';
import '../../core/title_kind.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/media.dart';
import 'collection_actions.dart';
import 'collection_filter.dart';
import 'collection_sections.dart';
import 'collection_shelf.dart';
import 'highlights_section.dart';
import 'history_launch.dart';

typedef TitleTest = bool Function(MediaKindDto kind, MediaRefDto reference);

List<Widget> collectionBody(
  WidgetRef ref, {
  required CollectionFilter filter,
  required CollectionActions actions,
  required void Function(MediaKindDto kind, MediaRefDto reference) onTitle,
  required void Function(String route, Object extra) onGo,
  required TitleTest? needsNetwork,
}) {
  final kind = filter.kind;
  final waiting = ref.watch(gatheredWaitingProvider(kind));
  final favorites = ref.watch(gatheredFavoritesProvider(kind));
  final history = ref.watch(gatheredHistoryProvider(kind));
  final novels = kind == null || kind == TitleKind.novel;
  return [
    if (filter.shows(CollectionPart.waiting))
      ...continueSection(
        kind,
        arrangeHistory(waiting.items, const CollectionFilter()),
        (item) => onTitle(item.kind, item.reference),
        needsNetwork: needsNetwork == null
            ? null
            : (item) => needsNetwork(item.kind, item.reference),
      ),
    if (novels && filter.part == CollectionPart.all)
      ..._highlights(ref, actions, onGo, quiet: kind == null),
    if (kind != TitleKind.film && filter.shows(CollectionPart.favorites))
      ..._part(
        favorites,
        'Favorit belum bisa dimuat.',
        favoritesSection(
          kind,
          arrangeFavorites(favorites.items, filter.order),
          (item) => onTitle(item.kind, item.reference),
          actions.removeFavorite,
          needsNetwork: needsNetwork == null
              ? null
              : (item) => needsNetwork(item.kind, item.reference),
        ),
      ),
    if (filter.shows(CollectionPart.history))
      ..._part(
        history,
        'Riwayat belum bisa dimuat.',
        historySection(
          kind,
          arrangeHistory(history.items, filter),
          (item) => onGo(historyRoute(item), historyRequest(item)),
          actions.removeHistory,
          () => actions.clearHistory(kind),
          filtered: filter.state != HistoryState.all,
        ),
      ),
  ];
}

List<Widget> _part<T>(Gathered<T> found, String failure, List<Widget> section) {
  if (found.items.isEmpty && found.loading) {
    return const [SliverToBoxAdapter(child: SectionLoading())];
  }
  return [
    if (found.items.isNotEmpty || !found.failed) ...section,
    if (found.failed) SliverToBoxAdapter(child: EmptyNote(text: failure)),
  ];
}

List<Widget> _highlights(
  WidgetRef ref,
  CollectionActions actions,
  void Function(String route, Object extra) onGo, {
  required bool quiet,
}) {
  final found = ref.watch(highlightsProvider);
  final items = found.value;
  if (quiet && (items == null || items.isEmpty)) return const [];
  if (items == null) {
    return [
      SliverToBoxAdapter(
        child: found.hasError
            ? const EmptyNote(text: 'Sorotan belum bisa dimuat.')
            : const SectionLoading(),
      ),
    ];
  }
  return highlightsSection(
    items,
    (item) => onGo(Routes.novel, highlightRequest(item)),
    actions.removeHighlight,
  );
}
