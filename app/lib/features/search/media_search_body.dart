import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/active_filter_chips.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/filter_bar.dart' show ActiveFilter;
import '../../widgets/infinite_footer.dart';
import '../../widgets/infinite_scroll.dart';
import 'found_title.dart';
import 'search_filter_menu.dart';
import 'search_idle.dart';
import 'search_matches.dart';
import 'search_note.dart';
import 'search_notifier.dart';
import 'search_scope.dart';
import 'search_state.dart';
import 'search_tab_header.dart';
import 'side_matches.dart';
import 'title_grid.dart';

class MediaSearchBody extends ConsumerWidget {
  const MediaSearchBody({
    super.key,
    required this.scope,
    required this.kind,
    required this.onPick,
    this.scopeFilter,
  });

  final SearchScope scope;
  final MediaKindDto kind;
  final ValueChanged<String> onPick;
  final ActiveFilter? scopeFilter;

  bool get _inAll => scope == SearchScope.all;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(searchProvider(kind));
    final notifier = ref.read(searchProvider(kind).notifier);
    final active = activeSearchFilters(state, notifier);
    final sides = _inAll && active.isEmpty && !state.isIdle
        ? ref.watch(sideMatchesProvider(state.ranQuery.trim()))
        : noSideMatches;
    return InfiniteScroll(
      enabled:
          !state.isIdle &&
          state.hasNext &&
          state.status == SearchStatus.loaded &&
          !state.autoLoadPaused,
      onMore: notifier.loadMore,
      builder: (context, scroll) => CustomScrollView(
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: searchBodyTop(context))),
          SliverToBoxAdapter(
            child: ActiveFilterChips(active: [?scopeFilter, ...active]),
          ),
          if (state.isIdle)
            SearchIdle(
              scope: scope,
              kind: kind,
              onPick: onPick,
              onClear: notifier.clearRecent,
            )
          else
            ..._results(context, state, notifier, sides),
          const SliverToBoxAdapter(child: DockSpace()),
        ],
      ),
    );
  }

  List<Widget> _results(
    BuildContext context,
    SearchState state,
    SearchNotifier notifier,
    SideMatches sides,
  ) {
    final early =
        state.status == SearchStatus.idle ||
        state.status == SearchStatus.loading;
    if (early || sides.waiting) return const [SearchWait()];
    final titles = inTurns([
      titlesOf(titleKindOf(kind), state.visible),
      ...sides.titles,
    ]);
    final people = SliverToBoxAdapter(
      child: PeopleMatches(people: sides.people),
    );
    final failed = state.status == SearchStatus.failed;
    if (titles.isNotEmpty) {
      return [
        people,
        TitleGrid(
          title: countTitle(titles.length, more: state.hasNext),
          titles: titles,
          onOpen: (title) {
            notifier.remember();
            openFound(context, title);
          },
        ),
        _footer(state, notifier),
      ];
    }
    if (failed && state.cards.isEmpty) {
      return [SearchNote.failed(error: state.error, onRetry: notifier.retry)];
    }
    if (failed) return [people, _footer(state, notifier)];
    if (state.hasNext && !state.autoLoadPaused) {
      return [people, const SearchWait()];
    }
    return [
      people,
      if (sides.people.values.every((found) => found.isEmpty))
        SearchNote.empty(typed: state.query.isNotEmpty, inAll: _inAll),
      if (state.hasNext) _footer(state, notifier),
    ];
  }

  Widget _footer(SearchState state, SearchNotifier notifier) {
    return SliverToBoxAdapter(
      child: InfiniteFooter(
        hasMore: state.hasNext,
        loading: state.status == SearchStatus.loadingMore,
        failed: state.status == SearchStatus.failed,
        paused: state.autoLoadPaused,
        onMore: notifier.loadMore,
      ),
    );
  }
}
