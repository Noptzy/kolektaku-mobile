import 'package:flutter/widgets.dart';

import '../../src/rust/dto/films.dart';
import '../../widgets/infinite_footer.dart';
import '../../widgets/media_grid.dart';
import '../../widgets/state_view.dart';
import 'film_cards.dart';
import 'film_failure.dart';
import 'films_notifier.dart';
import 'films_state.dart';

const _stateHeight = 360.0;

List<Widget> filmGridSlivers({
  required FilmsState state,
  required FilmsNotifier notifier,
  required ValueChanged<FilmRefDto> onOpen,
}) {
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
      onTap: (card) => onOpen(filmRefOf(card.reference)!),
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
