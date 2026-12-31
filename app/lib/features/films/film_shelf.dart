import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/near_titles.dart';
import '../detail/gallery/gallery_logic.dart';
import '../detail/page/title_lead.dart';
import '../watch/leave_to_detail.dart';
import '../watch/watch_gallery.dart';
import '../watch/watch_shelf.dart';
import 'film_cards.dart';
import 'film_parts.dart';
import 'film_info.dart';
import 'film_providers.dart';

WatchShelf filmShelf(
  BuildContext context,
  WidgetRef ref, {
  required FilmRefDto film,
  required int season,
  required FilmDetailDto? detail,
  required List<FilmProgressDto> watched,
  List<FilmEpisodeDto> episodes = const [],
  Widget? picker,
  Widget? away,
  int? shownCount,
}) {
  final movie = film.kind == FilmKindDto.movie;
  final art = TitleArtView.watch(ref, filmReference(film)).art;
  final related = detail?.related ?? const <FilmCardDto>[];
  return WatchShelf(
    progress: seasonProgress(watched, season),
    onEpisode: () => ref.invalidate(filmProgressProvider(film)),
    picker: picker,
    away: away,
    shownCount: shownCount,
    logo: art.logo,
    year: detail?.card.year,
    minutes: detail?.minutes,
    onDetail: () => leaveToDetail(context, Routes.film, film),
    parts: detail == null
        ? const []
        : [
            ...galleryPart(
              detail.card.title,
              galleryPictures(
                cover: detail.card.posterHdUrl ?? detail.card.posterUrl,
                banner: detail.backdropUrl,
                art: art,
                stills: [
                  for (final one in episodes)
                    (name: 'Episode ${one.number}', url: one.thumbnailUrl),
                ],
                trailer: detail.trailer,
              ),
            ),
            ...filmPeopleParts(context, detail),
          ],
    near: [
      for (final one in related)
        nearFilm(
          one,
          onTap: (picked) =>
              context.push<void>(Routes.film, extra: picked.reference),
        ),
    ],
    alike: movie || related.isEmpty ? null : FilmRelatedRail(films: related),
  );
}
