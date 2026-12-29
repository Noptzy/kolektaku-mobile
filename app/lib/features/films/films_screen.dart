import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/infinite_footer.dart';
import '../../widgets/infinite_scroll.dart';
import '../../widgets/media_grid.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/state_view.dart';
import 'film_cards.dart';
import 'film_failure.dart';
import 'film_kind_switch.dart';
import 'film_providers.dart';
import 'film_search_field.dart';
import 'films_notifier.dart';
import 'films_state.dart';
import 'waiting_films_rail.dart';

const _shelfKey = 'shelf';
const _stateHeight = 360.0;

class FilmsScreen extends ConsumerWidget {
  const FilmsScreen({super.key, this.query});

  final String? query;

  Future<void> _open(
    BuildContext context,
    WidgetRef ref,
    FilmRefDto film,
  ) async {
    await context.push(Routes.film, extra: film);
    ref.invalidate(waitingFilmsProvider);
  }

  Future<void> _pickShelf(
    BuildContext context,
    FilmsState state,
    FilmsNotifier notifier,
  ) async {
    final choice = await showFilterSheet(
      context,
      sections: [
        FilterSection(
          key: _shelfKey,
          title: 'Urutan',
          options: [
            for (final shelf in FilmShelfDto.values)
              FilterOption(shelf.name, shelfLabel(shelf)),
          ],
        ),
      ],
      current: {_shelfKey: state.shelf.name},
      initial: {_shelfKey: FilmShelfDto.trending.name},
    );
    final picked = choice?[_shelfKey];
    if (picked == null) return;
    await notifier.showShelf(FilmShelfDto.values.byName(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(filmsProvider);
    final notifier = ref.read(filmsProvider.notifier);
    final browsing = state.query.isEmpty;
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        child: InfiniteScroll(
          enabled: state.hasNext && state.status == FilmsStatus.loaded,
          onMore: notifier.loadMore,
          builder: (context, scroll) => CustomScrollView(
            controller: scroll,
            slivers: [
              const SliverToBoxAdapter(
                child: ScreenHeader(title: 'Film & series'),
              ),
              SliverToBoxAdapter(child: _tools(state, notifier)),
              if (browsing)
                SliverToBoxAdapter(
                  child: WaitingFilmsRail(
                    onOpen: (film) => _open(context, ref, film),
                  ),
                ),
              if (browsing)
                SliverToBoxAdapter(
                  child: FilterBar(
                    onOpen: () => _pickShelf(context, state, notifier),
                    active: [
                      if (state.shelf != FilmShelfDto.trending)
                        ActiveFilter(
                          label: shelfLabel(state.shelf),
                          onRemove: () =>
                              notifier.showShelf(FilmShelfDto.trending),
                        ),
                    ],
                  ),
                ),
              ..._films(context, ref, state, notifier),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tools(FilmsState state, FilmsNotifier notifier) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        0,
        Spacing.screenGutter,
        Spacing.lg,
      ),
      child: Column(
        spacing: Spacing.md,
        children: [
          FilmKindSwitch(value: state.kind, onChanged: notifier.showKind),
          FilmSearchField(
            initial: query,
            placeholder: state.kind == FilmKindDto.movie
                ? 'Cari judul film'
                : 'Cari judul series',
            onChanged: notifier.type,
            onSubmitted: notifier.search,
          ),
        ],
      ),
    );
  }

  List<Widget> _films(
    BuildContext context,
    WidgetRef ref,
    FilmsState state,
    FilmsNotifier notifier,
  ) {
    if (state.status == FilmsStatus.loading) {
      return const [MediaGridSkeletonSliver()];
    }
    if (state.films.isEmpty) {
      final empty = state.status == FilmsStatus.failed
          ? FilmFailure(error: state.error, onRetry: notifier.retry)
          : const StateView.empty(
              title: 'Judul tidak ditemukan',
              message: 'Coba kata lain atau periksa ejaannya.',
            );
      return [
        SliverToBoxAdapter(
          child: SizedBox(height: _stateHeight, child: empty),
        ),
      ];
    }
    return [
      MediaGridSliver(
        cards: [for (final film in state.films) filmCard(film)],
        onTap: (card) => _open(
          context,
          ref,
          state.films
              .firstWhere(
                (film) => filmReference(film.reference) == card.reference,
              )
              .reference,
        ),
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
}
