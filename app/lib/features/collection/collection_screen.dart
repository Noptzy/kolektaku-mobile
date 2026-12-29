import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/title_kind.dart';
import '../../data/providers/connectivity_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/active_filter_chips.dart';
import '../../widgets/dock_inset.dart';
import '../../widgets/filter_bar.dart';
import '../../widgets/filter_sheet.dart';
import '../../widgets/refresh_on_visible.dart';
import '../../widgets/scope_chips.dart';
import '../detail/detail_request.dart';
import '../films/film_cards.dart';
import '../offline/offline_titles.dart';
import 'collection_actions.dart';
import 'collection_body.dart';
import 'collection_filter.dart';
import 'collection_header.dart';
import 'collection_logic.dart';

const _kinds = [
  null,
  TitleKind.anime,
  TitleKind.film,
  TitleKind.manga,
  TitleKind.novel,
];

class CollectionScreen extends ConsumerStatefulWidget {
  const CollectionScreen({super.key});

  @override
  ConsumerState<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends ConsumerState<CollectionScreen> {
  CollectionFilter _filter = const CollectionFilter();

  CollectionActions get _actions =>
      CollectionActions(context: context, ref: ref);

  void _refresh() {
    if (mounted) _actions.refresh();
  }

  void _choose(FilterChoice choice) =>
      setState(() => _filter = _filter.withChoice(choice));

  bool _needsNetwork(MediaKindDto kind, MediaRefDto reference) =>
      ref.read(offlineProvider) &&
      !ref.read(downloadedTitlesProvider).contains((
        kind: kind,
        reference: reference,
      ));

  Future<void> _go(String route, Object extra) async {
    await context.push(route, extra: extra);
    _refresh();
  }

  Future<void> _openTitle(MediaKindDto kind, MediaRefDto reference) async {
    if (_needsNetwork(kind, reference)) {
      return ShadToaster.of(context).show(
        const ShadToast(description: Text('$needsInternet untuk membukanya.')),
      );
    }
    final film = filmRefOf(reference);
    if (film != null) return _go(Routes.film, film);
    return _go(Routes.detail, DetailRequest(kind: kind, reference: reference));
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

  @override
  Widget build(BuildContext context) {
    ref.watch(downloadedTitlesProvider);
    final active = _filter.active;
    return RefreshOnVisible(
      onVisible: _refresh,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: CollectionHeader(
              filterCount: active.length,
              onFilter: _openFilters,
            ),
          ),
          SliverToBoxAdapter(
            child: ScopeChips(
              options: [
                for (final kind in _kinds)
                  (
                    key: Key('kind-${kind?.name ?? 'all'}'),
                    value: kind,
                    label: kindScopeLabel(kind),
                  ),
              ],
              selected: _filter.kind,
              onChanged: (kind) =>
                  setState(() => _filter = _filter.withKind(kind)),
            ),
          ),
          if (active.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SizedBox(height: Spacing.md)),
            SliverToBoxAdapter(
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
          ],
          ...collectionBody(
            ref,
            filter: _filter,
            actions: _actions,
            onTitle: _openTitle,
            onGo: _go,
            needsNetwork: ref.watch(offlineProvider) ? _needsNetwork : null,
          ),
          const SliverToBoxAdapter(child: DockSpace(extra: Spacing.xxl)),
        ],
      ),
    );
  }
}
