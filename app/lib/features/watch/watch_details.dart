import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/near_tile.dart';
import '../../widgets/section_box.dart';
import '../detail/episode_info_map.dart';
import '../detail/episode_section.dart';
import '../detail/episode_window.dart';
import '../detail/page/season_part.dart';
import 'episodes_sheet.dart';
import 'scene_estimate_bar.dart';
import 'short_film_notice.dart';
import 'title_shelf.dart' show similarTitle;
import 'watch_controller.dart';
import 'watch_heading.dart';
import 'watch_labels.dart';
import 'watch_layout.dart';
import 'watch_shelf.dart';
import 'watch_switched_note.dart';

const briefSeason = 8;

bool isBriefShelf(
  WatchController controller,
  WatchShelf shelf,
  EpisodeInfos infos,
) {
  if (isMovie(controller.request)) return true;
  final units = controller.units;
  final count = shelf.shownCount ?? units.length;
  if (count <= briefSeason) return true;
  return shelf.away == null && isBareList(units, infos, MediaKindDto.anime);
}

class WatchDetails {
  const WatchDetails({
    required this.controller,
    required this.infos,
    required this.art,
    required this.shelf,
    required this.playing,
    required this.descending,
    required this.onToggleOrder,
    required this.onLeave,
  });

  final WatchController controller;
  final EpisodeInfos infos;
  final String? art;
  final WatchShelf shelf;
  final Key playing;
  final bool descending;
  final VoidCallback onToggleOrder;
  final VoidCallback onLeave;

  VoidCallback? get onDetail => shelf.onDetail == null
      ? null
      : () {
          onLeave();
          shelf.onDetail!();
        };

  Future<void> showAll(BuildContext context) => showEpisodesSheet(
    context,
    units: controller.units,
    current: controller.current,
    kind: controller.request.kind,
    infos: infos,
    art: art,
    onPick: controller.goTo,
  );

  WatchParts partsFor(BuildContext context) {
    final panelled = hasWatchPanel(context);
    final brief = isBriefShelf(controller, shelf, infos);
    final list = _shelf();
    final nears = brief && (panelled || list == null) && shelf.near.isNotEmpty;
    final alike = shelf.alike;
    return (
      head: _Head(details: this),
      side: [?list, if (nears) _nears()],
      more: [
        ...shelf.parts,
        if (!nears && alike != null) SliverToBoxAdapter(child: alike),
      ],
    );
  }

  Widget? _shelf() {
    if (isMovie(controller.request)) return null;
    final units = controller.units;
    final picker = shelf.picker;
    final list = shelf.away ?? (units.isEmpty ? null : _episodes(units));
    if (picker == null && list == null) return null;
    return SliverMainAxisGroup(
      slivers: [
        if (picker != null) SeasonPart(child: picker),
        ?list,
      ],
    );
  }

  Widget _episodes(List<UnitDto> units) => EpisodeSection(
    units: units,
    kind: controller.request.kind,
    infos: infos,
    art: art,
    progress: shelf.progress,
    focus: controller.current,
    nowPlaying: controller.current,
    playingKey: playing,
    descending: descending,
    onToggleOrder: onToggleOrder,
    onOpen: controller.goTo,
  );

  Widget _nears() => SliverToBoxAdapter(
    child: SectionBox(
      title: similarTitle,
      child: NearList(titles: shelf.near),
    ),
  );
}

class _Head extends StatelessWidget {
  const _Head({required this.details});

  final WatchDetails details;

  @override
  Widget build(BuildContext context) {
    final controller = details.controller;
    final request = controller.request;
    final session = controller.session;
    final scene = request.scene;
    final shelf = details.shelf;
    return Padding(
      padding: ScreenRoom.of(context).sides,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          WatchHeading(
            words: watchWords(
              request: request,
              infos: details.infos,
              current: controller.current,
              count: controller.units.length,
              shelf: shelf,
            ),
            logo: shelf.logo,
            isMovie: isMovie(request),
            onDetail: details.onDetail,
          ),
          if (controller.loaded?.switchedFrom != null)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: SwitchedNote(),
            ),
          ShortFilmGuard(controller: controller),
          if (scene != null && session != null)
            SceneEstimateBar(
              session: session,
              estimate: scene,
              onOthers: () => Navigator.of(context).maybePop(),
            ),
        ],
      ),
    );
  }
}
