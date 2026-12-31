import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/screen_room.dart';
import '../../core/title_kind.dart';
import '../../data/providers/library_providers.dart';
import '../../src/rust/dto/media.dart';
import 'recent_searches.dart';
import 'search_browse.dart';
import 'search_note.dart';
import 'search_scope.dart';
import 'title_grid.dart';

class SearchIdle extends ConsumerWidget {
  const SearchIdle({
    super.key,
    required this.scope,
    required this.kind,
    required this.onPick,
    required this.onClear,
  });

  final SearchScope scope;
  final MediaKindDto kind;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;

  Widget _browse(BuildContext context, WidgetRef ref) {
    final only = scope == SearchScope.all ? null : titleKindOf(kind);
    final browse = ref.watch(searchBrowseProvider(only));
    if (browse.loading) return const SearchWait();
    if (browse.titles.isNotEmpty) {
      return TitleGrid(
        title: scope.browseTitle,
        titles: browse.titles,
        onOpen: (title) => openFound(context, title),
      );
    }
    final error = browse.error;
    if (error == null) return const SearchNote.hint();
    return SearchNote.failed(
      error: error,
      onRetry: () => retryBrowse(ref, only),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentSearchesProvider(kind)).value ?? const [];
    return SliverMainAxisGroup(
      slivers: [
        if (recent.isNotEmpty)
          SliverPadding(
            padding: EdgeInsets.only(bottom: ScreenRoom.of(context).sectionGap),
            sliver: SliverToBoxAdapter(
              child: RecentSearches(
                recent: recent,
                onPick: onPick,
                onClear: onClear,
              ),
            ),
          ),
        _browse(context, ref),
      ],
    );
  }
}
