import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../data/providers/connectivity_providers.dart';
import '../../widgets/active_filter_chips.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/refresh_on_visible.dart';
import '../offline/offline_titles.dart';
import 'collection_actions.dart';
import 'collection_body.dart';
import 'collection_doors.dart';
import 'collection_filter.dart';
import 'collection_header.dart';
import 'collection_shelf.dart';
import 'history_page.dart';

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  final ScrollController _scroll = ScrollController();
  CollectionFilter _filter = const CollectionFilter();
  bool _whole = false;

  CollectionActions get _actions =>
      CollectionActions(context: context, ref: ref);

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _refresh() {
    if (mounted) _actions.refresh();
  }

  void _choose(FilterChoice choice) =>
      setState(() => _filter = _filter.withChoice(choice));

  void _show({required bool whole}) {
    setState(() => _whole = whole);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Future<void> _openFilters() async {
    final choice = await showFilterSheet(
      context,
      sections: collectionSections,
      current: _filter.choice,
      initial: const CollectionFilter().choice,
    );
    if (choice != null && mounted) _choose(choice);
  }

  Widget _history(CollectionDoors doors) => HistoryPage(
    items: arrangeHistory(
      ref.watch(gatheredHistoryProvider(_filter.kind)).items,
      _filter,
    ),
    needsNetwork: (item) => doors.needsNetwork(item.kind, item.reference),
    onOpen: doors.resume,
    onRemove: _actions.removeHistory,
    onClear: _filter.state == HistoryState.all
        ? () => _actions.clearHistory(_filter.kind)
        : null,
    onClose: () => _show(whole: false),
  );

  @override
  Widget build(BuildContext context) {
    ref.watch(downloadedTitlesProvider);
    ref.watch(offlineProvider);
    final active = _filter.active;
    final doors = CollectionDoors(context: context, ref: ref, onBack: _refresh);
    return PopScope(
      canPop: !_whole,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(whole: false);
      },
      child: RefreshOnVisible(
        onVisible: _refresh,
        child: CustomScrollView(
          controller: _scroll,
          slivers: [
            SliverToBoxAdapter(
              child: CollectionHeader(
                filterCount: active.length,
                onFilter: _openFilters,
              ),
            ),
            if (active.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.only(top: Spacing.sm),
                sliver: SliverToBoxAdapter(
                  child: ActiveFilterChips(
                    active: [
                      for (final (label, cleared) in active)
                        ActiveFilter(
                          label: label,
                          onRemove: () => _choose(cleared),
                        ),
                    ],
                  ),
                ),
              ),
            if (_whole)
              _history(doors)
            else
              CollectionBody(
                filter: _filter,
                actions: _actions,
                doors: doors,
                onWhole: () => _show(whole: true),
              ),
            const SliverToBoxAdapter(child: DockSpace(extra: Spacing.xxl)),
          ],
        ),
      ),
    );
  }
}
