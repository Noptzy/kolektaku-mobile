import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/near_titles.dart';
import '../../widgets/summary_card.dart';
import '../detail/detail_actions.dart';
import '../detail/detail_info.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_request.dart';
import '../detail/gallery/gallery_logic.dart';
import '../detail/info_links.dart';
import '../detail/page/people_parts.dart';
import '../detail/page/title_lead.dart';
import 'leave_to_detail.dart';
import 'watch_gallery.dart';
import 'watch_shelf.dart';

const similarTitle = 'Mirip dengan ini';

WatchShelf titleShelf(
  BuildContext context,
  WidgetRef ref,
  DetailRequest playing,
  DetailViewDto? view, {
  Widget? picker,
  Widget? away,
  int? shownCount,
}) {
  final detail = view?.catalog?.detail;
  final progress = ref.watch(unitProgressProvider(playing)).value ?? const {};
  void refresh() => ref.invalidate(unitProgressProvider(playing));
  final art = TitleArtView.watch(ref, playing.reference).art;
  void leave() => leaveToDetail(context, Routes.detail, playing);
  if (view == null || detail == null) {
    return WatchShelf(
      progress: progress,
      onEpisode: refresh,
      logo: art.logo,
      onDetail: leave,
    );
  }
  final info = DetailInfo.fromView(view, playing.kind);
  final actions = DetailActions(
    context: context,
    ref: ref,
    request: playing,
    info: info,
  );
  final alike = detail.recommendations;
  return WatchShelf(
    progress: progress,
    onEpisode: refresh,
    picker: picker,
    away: away,
    shownCount: shownCount,
    logo: art.logo,
    minutes: info.durationMinutes,
    onDetail: leave,
    parts: [
      ...galleryPart(
        info.title,
        galleryPictures(
          cover: info.coverUrl,
          banner: info.bannerUrl,
          art: art,
          stills: [
            for (final one in detail.episodes)
              (name: 'Episode ${one.number.round()}', url: one.thumbnailUrl),
          ],
          trailer: info.trailer,
        ),
      ),
      ...peopleParts(
        detail,
        actions,
        onStudio: (studio) => openStudioFrom(context, ref, studio),
      ),
    ],
    near: [
      for (final one in alike) nearSummary(one, onTap: actions.openSummary),
    ],
    alike: alike.isEmpty
        ? null
        : MediaRail(
            title: similarTitle,
            cards: [for (final one in alike) cardFromSummary(one)],
            onTap: (card) => actions.openSummary(
              alike.firstWhere((one) => one.id == card.reference.id),
            ),
          ),
  );
}
