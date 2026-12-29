import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../src/rust/dto/sources.dart';
import '../../widgets/state_view.dart';
import '../detail/detail_info.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_request.dart';
import '../detail/detail_units.dart';
import '../detail/release_note.dart';
import '../detail/title_watch_request.dart';
import '../detail/units_sliver.dart';
import 'watch_request.dart';

class TitleSeasonSliver extends ConsumerStatefulWidget {
  const TitleSeasonSliver({
    super.key,
    required this.season,
    required this.onOpen,
  });

  final DetailRequest season;
  final ValueChanged<WatchRequest> onOpen;

  @override
  ConsumerState<TitleSeasonSliver> createState() => _TitleSeasonSliverState();
}

class _TitleSeasonSliverState extends ConsumerState<TitleSeasonSliver> {
  bool _descending = false;

  DetailRequest get _season => widget.season;

  Widget _failure() => SliverToBoxAdapter(
    child: SizedBox(
      height: 260,
      child: StateView.error(
        title: 'Ada yang tidak beres',
        message: 'Musim ini belum bisa dimuat.',
        actionLabel: 'Coba lagi',
        onAction: () => ref.invalidate(detailProvider(_season)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final detail = ref.watch(detailProvider(_season));
    final view = detail.value;
    if (view == null) {
      return detail.hasError ? _failure() : const UnitsLoading();
    }
    final info = DetailInfo.fromView(view, _season.kind);
    final shown = watchUnits(ref, _season, view, null);
    return UnitsSliver(
      units: shown.units,
      view: view,
      kind: _season.kind,
      progress: ref.watch(unitProgressProvider(_season)).value ?? const {},
      descending: _descending,
      focus: null,
      onToggleOrder: () => setState(() => _descending = !_descending),
      onRetry: () => ref.invalidate(unitsProvider),
      onPlay: (unit) => _open(info, unit, shown),
      unreleased: isUnreleased(info.status),
      releaseLabel: releaseDateLabel(info.startDate),
    );
  }

  void _open(DetailInfo info, UnitDto unit, DetailUnits shown) {
    final source = shown.onQuick ? null : shown.units.value?.source;
    widget.onOpen(
      titleWatchRequest(_season, info, unit.number, source: source),
    );
  }
}
