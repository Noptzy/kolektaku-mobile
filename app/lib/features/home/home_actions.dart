import 'package:flutter/foundation.dart';

import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../src/rust/dto/library.dart';
import '../search/search_scope.dart';
import 'hero/hero_item.dart';

class HomeActions {
  const HomeActions({
    required this.onOpen,
    required this.onPlay,
    required this.onResume,
    required this.onTitle,
    required this.onAll,
  });

  final void Function(TitleKind kind, MediaCardDto card) onOpen;
  final void Function(HeroItem item) onPlay;
  final ValueChanged<ProgressDto> onResume;
  final ValueChanged<ProgressDto> onTitle;
  final ValueChanged<SearchScope> onAll;
}
