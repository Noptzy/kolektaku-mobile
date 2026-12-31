import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme/screen_room.dart';
import '../../core/title_kind.dart';
import '../../data/providers/download_providers.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/state_view.dart';
import '../home/resume_rail.dart';
import '../offline/offline_titles.dart';
import '../search/title_grid.dart' show SearchWait;
import 'collection_actions.dart';
import 'collection_doors.dart';
import 'collection_filter.dart';
import 'collection_logic.dart';
import 'collection_sections.dart';
import 'collection_shelf.dart';
import 'highlights_section.dart';
import 'history_launch.dart';

class CollectionBody extends ConsumerWidget {
  const CollectionBody({
    super.key,
    required this.filter,
    required this.actions,
    required this.doors,
    required this.onWhole,
  });

  final CollectionFilter filter;
  final CollectionActions actions;
  final CollectionDoors doors;
  final VoidCallback onWhole;

  Widget _box(Widget child) => SliverToBoxAdapter(child: child);

  List<Widget> _highlights(WidgetRef ref) {
    final kind = filter.kind;
    if (filter.part != CollectionPart.all) return const [];
    if (kind != null && kind != TitleKind.novel) return const [];
    final found = ref.watch(highlightsProvider);
    final items = found.value;
    if (items == null) {
      return [
        if (found.hasError)
          _box(const EmptyNote(text: 'Sorotan belum bisa dimuat.')),
      ];
    }
    if (items.isEmpty && kind == null) return const [];
    return [
      HighlightsSection(
        items: items,
        onOpen: (item) => doors.go(Routes.novel, highlightRequest(item)),
        onRemove: actions.removeHighlight,
      ),
    ];
  }

  List<Widget> _downloads(WidgetRef ref) {
    if (filter.part != CollectionPart.all) return const [];
    final shelves = [
      for (final shelf in offlineShelves(
        ref.watch(downloadsProvider),
        ref.watch(gatheredHistoryProvider(null)).items,
      ))
        if (filter.kind == null ||
            kindOfTitle(shelf.kind, shelf.reference) == filter.kind)
          shelf,
    ];
    if (shelves.isEmpty) return const [];
    return [
      _box(
        DownloadedRail(
          shelves: shelves,
          onOpen: (shelf) => doors.title(shelf.kind, shelf.reference),
          onAll: () => ref.context.push(Routes.downloads),
        ),
      ),
    ];
  }

  Widget _nothing(BuildContext context, {required bool waiting}) {
    if (waiting) return const SearchWait();
    return _box(
      StateView.empty(
        title: 'Masih kosong',
        message: filter.active.isEmpty
            ? 'Judul yang kamu buka atau simpan akan muncul di sini.'
            : 'Tidak ada yang cocok dengan filter ini.',
        actionLabel: filter.active.isEmpty ? 'Cari judul' : null,
        onAction: () => context.go(Routes.search),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kind = filter.kind;
    final history = ref.watch(gatheredHistoryProvider(kind));
    final saved = ref.watch(gatheredFavoritesProvider(kind));
    final opened = filter.shows(CollectionPart.history)
        ? latestPerTitle(arrangeHistory(history.items, filter))
        : const <Never>[];
    final kept = filter.shows(CollectionPart.favorites)
        ? arrangeFavorites(saved.items, filter.order)
        : const <Never>[];
    bool away(MediaKindDto kind, MediaRefDto reference) =>
        doors.needsNetwork(kind, reference);
    final sections = [
      if (opened.isNotEmpty)
        _box(
          ResumeRail(
            title: 'Riwayat',
            items: opened,
            onAll: onWhole,
            dimmedOf: (item) => away(item.kind, item.reference),
            onOpen: doors.resume,
            onHold: (item) => doors.title(item.kind, item.reference),
          ),
        ),
      if (history.failed)
        _box(const EmptyNote(text: 'Riwayat belum bisa dimuat.')),
      if (kept.isNotEmpty)
        SavedGrid(
          items: kept,
          needsNetwork: (item) => away(item.kind, item.reference),
          onOpen: (item) => doors.title(item.kind, item.reference),
          onHold: actions.removeFavorite,
        ),
      if (saved.failed)
        _box(const EmptyNote(text: 'Simpanan belum bisa dimuat.')),
      ..._highlights(ref),
      ..._downloads(ref),
    ];
    final gap = ScreenRoom.of(context).sectionGap;
    return SliverMainAxisGroup(
      slivers: [
        for (final section in sections) ...[
          _box(SizedBox(height: gap)),
          section,
        ],
        if (opened.isEmpty && kept.isEmpty && !history.failed && !saved.failed)
          if (sections.isEmpty || filter.kind == TitleKind.novel)
            _nothing(context, waiting: history.loading || saved.loading),
      ],
    );
  }
}
