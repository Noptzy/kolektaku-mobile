import 'package:flutter/widgets.dart';

import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../episode_info_map.dart';
import 'chapter_tile.dart';
import 'episode_tile.dart';

class UnitTile extends StatelessWidget {
  const UnitTile({
    super.key,
    required this.unit,
    required this.kind,
    required this.progress,
    required this.infos,
    required this.art,
    required this.current,
    required this.marked,
    required this.shape,
    required this.onTap,
  });

  final UnitDto unit;
  final MediaKindDto kind;
  final Map<double, ProgressDto> progress;
  final EpisodeInfos infos;
  final String? art;
  final bool current;
  final bool marked;
  final BorderRadius shape;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => kind == MediaKindDto.anime
      ? EpisodeTile(
          unit: unit,
          info: infos[unit.number],
          progress: progress[unit.number],
          art: art,
          current: current,
          marked: marked,
          shape: shape,
          onTap: onTap,
        )
      : ChapterTile(
          unit: unit,
          kind: kind,
          progress: progress[unit.number],
          current: current,
          marked: marked,
          shape: shape,
          onTap: onTap,
        );
}
