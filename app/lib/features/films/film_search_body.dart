import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/title_kind.dart';
import '../../widgets/active_filter_chips.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/filter_bar.dart' show ActiveFilter;
import '../../widgets/infinite_footer.dart';
import '../../widgets/infinite_scroll.dart';
import '../search/found_title.dart';
import '../search/search_note.dart';
import '../search/search_scope.dart';
import '../search/search_tab_header.dart';
import '../search/title_grid.dart';
import 'film_cards.dart';
import 'film_failure.dart';
import 'films_notifier.dart';
import 'films_state.dart';

const _failureHeight = 360.0;

class FilmSearchBody extends ConsumerWidget {
  const FilmSearchBody({super.key, required this.scope, this.scopeFilter});

  final SearchScope scope;
  final ActiveFilter? scopeFilter;

  List<Widget> _results(
    BuildContext context,
    FilmsState state,
    FilmsNotifier notifier,
  ) {
    if (state.kind != scope.films || state.status == FilmsStatus.loading) {
      return const [SearchWait()];
    }
    if (state.films.isEmpty) {
      return [
        if (state.status == FilmsStatus.failed)
          SliverToBoxAdapter(
            child: SizedBox(
              height: _failureHeight,
              child: FilmFailure(error: state.error, onRetry: notifier.retry),
            ),
          )
        else
          SearchNote.empty(typed: true, inAll: false),
      ];
    }
    return [
      TitleGrid(
        title: state.query.isEmpty
            ? scope.browseTitle
            : countTitle(state.films.length, more: state.hasNext),
        titles: titlesOf(TitleKind.film, state.films.map(filmCard)),
        onOpen: (title) => openFound(context, title),
      ),
      SliverToBoxAdapter(
        child: InfiniteFooter(
          hasMore: state.hasNext,
          loading: state.status == FilmsStatus.loadingMore,
          failed: state.status == FilmsStatus.failed,
          onMore: notifier.loadMore,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(filmsProvider);
    final notifier = ref.read(filmsProvider.notifier);
    return InfiniteScroll(
      enabled: state.hasNext && state.status == FilmsStatus.loaded,
      onMore: notifier.loadMore,
      builder: (context, scroll) => CustomScrollView(
        controller: scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        slivers: [
          SliverToBoxAdapter(child: SizedBox(height: searchBodyTop(context))),
          SliverToBoxAdapter(child: ActiveFilterChips(active: [?scopeFilter])),
          ..._results(context, state, notifier),
          const SliverToBoxAdapter(child: DockSpace()),
        ],
      ),
    );
  }
}
