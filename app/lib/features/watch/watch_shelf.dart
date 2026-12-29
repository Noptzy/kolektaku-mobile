import 'package:flutter/widgets.dart';

import '../../src/rust/dto/library.dart';

class WatchShelf {
  const WatchShelf({
    this.progress = const {},
    this.picker,
    this.away,
    this.onEpisode,
  });

  final Map<double, ProgressDto> progress;
  final Widget? picker;
  final Widget? away;
  final VoidCallback? onEpisode;
}
