import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/routes.dart';
import '../../core/theme/screen_room.dart';
import '../../data/providers/library_providers.dart';
import '../../platform/trailer_embed.dart';
import '../../platform/url_opener.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/page_tones.dart';
import '../../widgets/season_carousel/season_carousel.dart';
import '../detail/detail_info.dart';
import '../detail/info/info_panel.dart';
import '../detail/page/page_glide.dart';
import '../detail/page/season_part.dart';
import '../detail/page/title_lead.dart';
import '../detail/page/title_page.dart';
import '../detail/page/title_tools.dart';
import '../detail/trailer_sheet.dart';
import '../library/save_title.dart';
import '../profile/profile_doors.dart';
import '../profile/profile_request.dart';
import 'film_cards.dart';
import 'film_episodes_sliver.dart';
import 'film_folk.dart';
import 'film_info.dart';
import 'film_info_rows.dart';
import 'film_parts.dart';
import 'film_plan.dart';
import 'film_progress.dart';
import 'film_providers.dart';

class FilmDetailBody extends ConsumerStatefulWidget {
  const FilmDetailBody({super.key, required this.film, required this.detail});

  final FilmRefDto film;
  final FilmDetailDto detail;

  @override
  ConsumerState<FilmDetailBody> createState() => _FilmDetailBodyState();
}

class _FilmDetailBodyState extends ConsumerState<FilmDetailBody> {
  final GlobalKey _below = GlobalKey(debugLabel: 'below-lead');
  int? _season;

  FilmRefDto get _film => widget.film;
  FilmDetailDto get _detail => widget.detail;
  SavedKey get _saved =>
      (kind: MediaKindDto.anime, reference: filmReference(_film));

  Future<void> _play(FilmTargetDto target) async {
    await context.push<void>(
      Routes.filmWatch,
      extra: filmWatchRequest(
        target,
        title: _detail.card.title,
        coverUrl: _detail.card.posterUrl,
        synopsis: _detail.overview,
      ),
    );
    ref
      ..invalidate(filmProgressProvider(_film))
      ..invalidate(waitingFilmsProvider)
      ..invalidate(filmHistoryProvider);
  }

  FilmSeasonDto? _shownSeason(int? current) =>
      _detail.seasons
          .where((entry) => entry.number == (_season ?? current))
          .firstOrNull ??
      _detail.seasons.firstOrNull;

  SeasonArgs _argsOf(FilmSeasonDto season) =>
      (series: _film.id, season: season.number);

  TitleLead _lead(DetailInfo info, FilmSeasonDto? season) {
    final trailer = info.trailer;
    final episodes = season == null
        ? null
        : ref.watch(filmEpisodesProvider(_argsOf(season))).value;
    return TitleLead(
      info: info,
      look: TitleArtView.watch(ref, _saved.reference),
      isFilm: true,
      stills: [
        for (final one in episodes ?? const <FilmEpisodeDto>[])
          (name: 'Episode ${one.number}', url: one.thumbnailUrl),
      ],
      trailer:
          trailer != null &&
              trailerEmbedUrl(trailer.site, trailer.videoId) != null
          ? trailer
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final watched = ref.watch(filmProgressProvider(_film)).value ?? const [];
    final plan = planFilm(_detail, watched);
    final target = plan.target;
    final season = _shownSeason(target?.season);
    final info = filmInfo(_detail);
    final lead = _lead(info, season);
    final saved = ref.watch(savedProvider(_saved)).value ?? false;
    final trailer = lead.trailer;
    void save() => toggleSaved(
      context,
      ref,
      _saved,
      name: info.title,
      coverUrl: _detail.card.posterUrl,
      facts: factsOf(filmCard(_detail.card)),
    );
    final tools = target == null
        ? TitleTools.withoutVideo(
            isBook: false,
            onTrailer: trailer == null
                ? null
                : () => showTrailer(context, trailer, title: info.title),
            onMore: () => glideTo(_below),
            saved: saved,
            onSave: save,
          )
        : TitleTools(
            label: plan.label,
            isBook: false,
            onPlay: () => _play(target),
            saved: saved,
            onSave: save,
          );
    return PageTones(
      coverUrl: _detail.card.posterUrl,
      child: Builder(
        builder: (context) => TitlePage(
          tools: tools,
          below: _below,
          art: lead.art(context),
          lead: (sides) => lead.lead(
            context,
            sides: sides,
            tools: tools,
            onTrailer: (trailer) =>
                showTrailer(context, trailer, title: info.title),
          ),
          info: _info(context, info),
          sections: [
            if (season != null)
              SliverMainAxisGroup(
                slivers: [
                  if (_detail.seasons.length > 1)
                    SeasonPart(
                      child: SeasonCarousel<int>(
                        options: filmSeasonOptions(_detail),
                        selected: season.number,
                        onPicked: (number) => setState(() => _season = number),
                      ),
                    ),
                  _episodes(context, season, watched),
                ],
              ),
            ...filmPeopleParts(context, _detail),
            if (_detail.related.isNotEmpty)
              FilmRelatedPart(films: _detail.related),
          ],
        ),
      ),
    );
  }

  Widget? _info(BuildContext context, DetailInfo info) {
    final rows = filmInfoRows(_detail);
    void open(ProfileRequest request) => openProfile(context, request);
    final makers = crewFolk(_detail.facts.crew, open);
    if (!InfoPanel.worthShowing(rows, makers)) return null;
    return InfoPanel(
      rows: rows,
      makers: makers,
      links: info.links,
      doorOf: firmDoors(_detail.facts, open),
      onLink: (url) => ref.read(urlOpenerProvider).open(url),
      beside: infoSitsBeside(context),
    );
  }

  Widget _episodes(
    BuildContext context,
    FilmSeasonDto season,
    List<FilmProgressDto> watched,
  ) => FilmEpisodesSliver(
    season: _argsOf(season),
    watched: watched,
    sides: ScreenRoom.of(context).sides,
    art: _detail.backdropUrl ?? _detail.card.posterUrl,
    onPlay: (episode) => _play(
      FilmTargetDto(reference: _film, season: season.number, episode: episode),
    ),
  );
}
