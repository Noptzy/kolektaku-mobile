import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/infinite_scroll.dart';
import 'film_grid.dart';
import 'film_kind_switch.dart';
import 'films_notifier.dart';
import 'films_state.dart';

class FilmSearchBody extends ConsumerWidget {
  const FilmSearchBody({super.key});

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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                Spacing.screenGutter,
                Spacing.sm,
                Spacing.screenGutter,
                Spacing.lg,
              ),
              child: FilmKindSwitch(
                value: state.kind,
                onChanged: notifier.showKind,
              ),
            ),
          ),
          ...filmGridSlivers(
            state: state,
            notifier: notifier,
            onOpen: (film) => context.push(Routes.film, extra: film),
          ),
          const SliverToBoxAdapter(child: DockSpace()),
        ],
      ),
    );
  }
}
