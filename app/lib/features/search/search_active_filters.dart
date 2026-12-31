import '../../core/genre_names.dart';
import '../../widgets/filter_bar.dart';
import 'search_facets.dart';
import 'search_filters.dart';
import 'search_notifier.dart';
import 'search_scope.dart';
import 'search_state.dart';

List<ActiveFilter> activeSearchFilters(
  SearchState state,
  SearchNotifier notifier,
) {
  return [
    if (state.genre != null)
      ActiveFilter(
        label: genreLabel(state.genre!),
        onRemove: () => notifier.setFacets(
          year: state.year,
          airing: state.airing,
          origin: state.origin,
        ),
      ),
    if (state.format != SearchFormat.all)
      ActiveFilter(
        label: state.format.label,
        onRemove: () => notifier.setFormat(SearchFormat.all),
      ),
    if (state.airing != SearchAiring.all)
      ActiveFilter(
        label: state.airing.label,
        onRemove: () => notifier.setFacets(
          year: state.year,
          genre: state.genre,
          origin: state.origin,
        ),
      ),
    if (state.origin != SearchOrigin.all)
      ActiveFilter(
        label: 'Dari ${state.origin.label.toLowerCase()}',
        onRemove: () => notifier.setFacets(
          year: state.year,
          genre: state.genre,
          airing: state.airing,
        ),
      ),
    if (state.order != SearchOrder.relevance)
      ActiveFilter(
        label: state.order.label,
        onRemove: () => notifier.setOrder(SearchOrder.relevance),
      ),
    if (state.year != null)
      ActiveFilter(
        label: state.year!.label,
        onRemove: () => notifier.setYear(null),
      ),
  ];
}

ActiveFilter? scopeFilter(
  SearchScope scope,
  void Function(SearchScope scope) onShow,
) => scope == SearchScope.all
    ? null
    : ActiveFilter(label: scope.label, onRemove: () => onShow(SearchScope.all));
