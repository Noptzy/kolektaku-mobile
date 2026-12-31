import 'package:flutter/widgets.dart';

import '../../src/rust/dto/art.dart';
import '../../src/rust/dto/library.dart';
import '../../widgets/near_tile.dart';

class WatchShelf {
  const WatchShelf({
    this.progress = const {},
    this.picker,
    this.away,
    this.shownCount,
    this.onEpisode,
    this.logo,
    this.year,
    this.minutes,
    this.onDetail,
    this.parts = const [],
    this.near = const [],
    this.alike,
  });

  final Map<double, ProgressDto> progress;
  final Widget? picker;
  final Widget? away;
  final int? shownCount;
  final VoidCallback? onEpisode;
  final TitleLogoDto? logo;
  final int? year;
  final int? minutes;
  final VoidCallback? onDetail;
  final List<Widget> parts;
  final List<NearTitle> near;
  final Widget? alike;
}
