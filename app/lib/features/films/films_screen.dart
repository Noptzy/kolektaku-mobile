import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/infinite_scroll.dart';
import '../../widgets/screen_header.dart';
import 'film_grid.dart';
import 'film_kind_switch.dart';
import 'film_providers.dart';
import 'film_search_field.dart';
import 'films_notifier.dart';
import 'films_state.dart';
import 'waiting_films_rail.dart';

const _shelfKey = 'shelf';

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
              ...filmGridSlivers(
                state: state,
                notifier: notifier,
                onOpen: (film) => _open(context, ref, film),
              ),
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
}
