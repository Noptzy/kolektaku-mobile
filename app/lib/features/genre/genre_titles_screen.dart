import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/genre_names.dart';
import '../../core/kind_names.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/error.dart';
import '../../widgets/active_filter_chips.dart';
import '../../widgets/error_state_view.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/infinite_footer.dart';
import '../../widgets/infinite_scroll.dart';
import '../../widgets/screen_header.dart';
import '../../widgets/state_view.dart';
import '../search/found_title.dart';
import '../search/search_filter_button.dart';
import '../search/title_grid.dart';
import 'genre_filter_menu.dart';
import 'genre_notifier.dart';
import 'genre_state.dart';

class GenreTitlesScreen extends ConsumerStatefulWidget {
  const GenreTitlesScreen({super.key, required this.kind, required this.genre});

  final MediaKindDto kind;
  final GenreDto genre;

  @override
  ConsumerState<GenreTitlesScreen> createState() => _GenreTitlesScreenState();
}

class _GenreTitlesScreenState extends ConsumerState<GenreTitlesScreen> {
  late MediaKindDto _kind = widget.kind;

  GenreArgs get _args => (
    kind: _kind,
    slug: _kind == widget.kind ? widget.genre.slug : '',
    name: widget.genre.name,
  );

  GenreNotifier get _notifier => ref.read(genreProvider(_args).notifier);

  Future<void> _openFilters(GenreState state) async {
    final choice = await showFilterSheet(
      context,
      sections: genreSections(DateTime.now().year),
      current: genreChoice(_kind, state),
      initial: genreInitialChoice(widget.kind),
    );
    if (choice == null || !mounted) return;
    final kind = genreKindOf(choice, _kind);
    if (kind != _kind) {
      setState(() => _kind = kind);
      await WidgetsBinding.instance.endOfFrame;
    }
    if (mounted) await applyGenreChoice(_notifier, choice);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(genreProvider(_args));
    final active = activeGenreFilters(state, _notifier);
    final moved = _kind == widget.kind ? 0 : 1;
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: SafeArea(
        child: InfiniteScroll(
          enabled: state.hasNext && state.status == GenreStatus.loaded,
          onMore: _notifier.loadMore,
          builder: (context, scroll) => CustomScrollView(
            controller: scroll,
            slivers: [
              SliverToBoxAdapter(
                child: ScreenHeader(
                  title: genreLabel(widget.genre.name),
                  trailing: SearchFilterButton(
                    key: const Key('open-filters'),
                    count: active.length + moved,
                    onTap: () => _openFilters(state),
                  ),
                ),
              ),
              SliverToBoxAdapter(child: ActiveFilterChips(active: active)),
              ..._body(state),
              const SliverToBoxAdapter(child: SizedBox(height: Spacing.xl)),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(GenreState state) {
    if (state.status == GenreStatus.loading) return const [SearchWait()];
    if (state.cards.isEmpty) return [_nothing(state)];
    return [
      TitleGrid(
        title: countTitle(
          state.cards.length,
          more: state.hasNext,
          name: kindNoun(_kind),
        ),
        titles: titlesOf(titleKindOf(_kind), state.cards),
        onOpen: (title) => openFound(context, title),
      ),
      SliverToBoxAdapter(
        child: InfiniteFooter(
          hasMore: state.hasNext,
          loading: state.status == GenreStatus.loadingMore,
          failed: state.status == GenreStatus.failed,
          onMore: _notifier.loadMore,
        ),
      ),
    ];
  }

  Widget _nothing(GenreState state) {
    final error = state.error;
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 360,
        child: state.status != GenreStatus.failed
            ? const StateView.empty(
                title: 'Belum ada judul',
                message: 'Genre ini belum punya judul yang bisa ditampilkan.',
              )
            : error is BridgeError
            ? ErrorStateView(error: error, onRetry: _notifier.retry)
            : StateView.error(
                title: 'Ada yang tidak beres',
                message: 'Daftar genre belum bisa dimuat.',
                actionLabel: 'Coba lagi',
                onAction: _notifier.retry,
              ),
      ),
    );
  }
}

typedef GenreRouteArgs = ({MediaKindDto kind, GenreDto genre});
