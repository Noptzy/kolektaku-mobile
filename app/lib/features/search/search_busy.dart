import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/connectivity_providers.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/media.dart';
import '../films/films_notifier.dart';
import '../films/films_state.dart';
import 'search_browse.dart';
import 'search_notifier.dart';
import 'search_scope.dart';
import 'search_state.dart';
import 'side_matches.dart';

class SearchScopeChoice extends Notifier<SearchScope> {
  @override
  SearchScope build() => SearchScope.all;

  void pick(SearchScope scope) => state = scope;
}

final searchScopeProvider = NotifierProvider<SearchScopeChoice, SearchScope>(
  SearchScopeChoice.new,
);

final searchTabBusyProvider = Provider.autoDispose<bool>(
  (ref) => ref.watch(searchBusyProvider(ref.watch(searchScopeProvider))),
);

const _asking = {SearchStatus.loading, SearchStatus.loadingMore};
const _askingFilms = {FilmsStatus.loading, FilmsStatus.loadingMore};

final searchBusyProvider = Provider.autoDispose.family<bool, SearchScope>((
  ref,
  scope,
) {
  if (ref.watch(offlineProvider)) return false;
  if (scope.films != null) {
    return ref.watch(
      filmsProvider.select((films) => _askingFilms.contains(films.status)),
    );
  }
  final kind = scope.media ?? MediaKindDto.anime;
  final state = ref.watch(searchProvider(kind));
  if (state.isIdle) {
    final only = scope == SearchScope.all ? null : titleKindOf(kind);
    return ref.watch(searchBrowseProvider(only)).loading;
  }
  if (_asking.contains(state.status)) return true;
  final text = state.ranQuery.trim();
  final beside = scope == SearchScope.all && !state.hasFacets;
  return beside && ref.watch(sideMatchesProvider(text)).asking;
});
