import 'package:flutter/widgets.dart';

import '../../src/rust/dto/media.dart';
import '../../widgets/scope_chips.dart';

enum SearchScope {
  all('Semua', MediaKindDto.anime),
  anime('Anime', MediaKindDto.anime),
  film('Film & series', null),
  manga('Komik', MediaKindDto.manga),
  novel('Novel', MediaKindDto.novel);

  const SearchScope(this.label, this.media);

  final String label;
  final MediaKindDto? media;
}

SearchScope seedScope(MediaKindDto kind) => switch (kind) {
  MediaKindDto.anime => SearchScope.all,
  MediaKindDto.manga => SearchScope.manga,
  MediaKindDto.novel => SearchScope.novel,
};

class SearchScopeTabs extends StatelessWidget {
  const SearchScopeTabs({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final SearchScope selected;
  final ValueChanged<SearchScope> onChanged;

  @override
  Widget build(BuildContext context) {
    return ScopeChips(
      options: [
        for (final scope in SearchScope.values)
          (
            key: Key('search-scope-${scope.name}'),
            value: scope,
            label: scope.label,
          ),
      ],
      selected: selected,
      onChanged: onChanged,
    );
  }
}
