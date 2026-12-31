import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/library_providers.dart';
import '../../platform/url_opener.dart';
import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/page_tones.dart';
import '../../widgets/season_carousel/season_carousel.dart';
import 'detail_actions.dart';
import 'detail_info.dart';
import 'detail_providers.dart';
import 'detail_request.dart';
import 'folk/folk_lists.dart';
import 'info/info_panel.dart';
import 'info/info_rows.dart';
import 'info_links.dart';
import 'title_seasons.dart';
import 'page/aimed_units.dart';
import 'page/page_glide.dart';
import 'page/people_parts.dart';
import 'page/season_part.dart';
import 'page/title_lead.dart';
import 'page/title_page.dart';
import 'page/title_tools.dart';
import 'page/unit_deeds.dart';
import 'page/units_part.dart';

class DetailBody extends ConsumerStatefulWidget {
  const DetailBody({super.key, required this.request, required this.view});

  final DetailRequest request;
  final DetailViewDto view;

  @override
  ConsumerState<DetailBody> createState() => _DetailBodyState();
}

class _DetailBodyState extends ConsumerState<DetailBody> {
  late DetailRequest _aimed = widget.request;
  late final List<DetailRequest> _opened = [widget.request];
  final GlobalKey _below = GlobalKey(debugLabel: 'below-lead');
  String? _source;

  MediaDetailDto? get _detail => widget.view.catalog?.detail;

  void _pickSource(String? source) => setState(() => _source = source);

  void _aim(BigInt id, List<MediaSummaryDto> seasons) => setState(() {
    final picked = seasons.firstWhere((season) => season.id == id);
    _aimed = id == _detail?.summary.id
        ? widget.request
        : DetailRequest.catalog(picked);
    if (!_opened.contains(_aimed)) _opened.add(_aimed);
    _source = null;
  });

  @override
  Widget build(BuildContext context) {
    final request = widget.request;
    final info = DetailInfo.fromView(widget.view, request.kind);
    final actions = DetailActions(
      context: context,
      ref: ref,
      request: request,
      info: info,
    );
    final views = {
      for (final one in _opened)
        one: one == request
            ? AsyncData(widget.view)
            : ref.watch(detailProvider(one)),
    };
    final seasons = titleSeasons([
      for (final view in views.values) ?view.value?.catalog?.detail,
    ], known: ref.watch(seasonChainProvider(request)).value ?? const []);
    final aim = watchAimed(ref, _aimed, views[_aimed]!, _source);
    final deeds = UnitDeeds(
      context: context,
      ref: ref,
      aim: aim,
      pageInfo: info,
      onSource: _pickSource,
    );
    final trailer = info.trailer;
    final lead = TitleLead(
      info: info,
      look: TitleArtView.watch(ref, request.reference),
      isFilm: false,
      stills: [
        for (final one in _detail?.episodes ?? const [])
          (name: 'Episode ${one.number.round()}', url: one.thumbnailUrl),
      ],
      trailer:
          trailer != null && trailerUrl(trailer.site, trailer.videoId) != null
          ? trailer
          : null,
    );
    final saved = ref.watch(savedProvider(request.saved)).value ?? false;
    final playable = lead.trailer;
    final tools = aim.plan.absent
        ? TitleTools.withoutVideo(
            isBook: info.isBook,
            onTrailer: playable == null
                ? null
                : () => actions.openTrailer(playable),
            onMore: () => glideTo(_below),
            saved: saved,
            onSave: actions.toggleFavorite,
            menu: deeds.menu(),
          )
        : TitleTools(
            label: aim.plan.label,
            isBook: info.isBook,
            onPlay: aim.plan.enabled ? deeds.playPlan : null,
            saved: saved,
            onSave: actions.toggleFavorite,
            menu: deeds.menu(),
          );
    return PageTones(
      coverUrl: info.coverUrl,
      child: Builder(
        builder: (context) => TitlePage(
          tools: tools,
          below: _below,
          art: lead.art(context),
          lead: (sides) => lead.lead(
            context,
            sides: sides,
            tools: tools,
            notice: request.notice,
            onTrailer: actions.openTrailer,
            onGenre: (genre) => openGenre(context, request.kind, genre),
            onFact: (fact) => switch (_detail?.summary) {
              final summary? => factDoor(context, ref, summary, fact),
              null => null,
            },
          ),
          info: _info(context, info, actions),
          sections: [
            SliverMainAxisGroup(
              slivers: [
                if (seasons.length > 1)
                  SeasonPart(
                    child: SeasonCarousel<BigInt>(
                      options: titleSeasonOptions(seasons),
                      selected:
                          aim.view?.catalog?.detail.summary.id ??
                          _aimed.reference.id,
                      onPicked: (id) => _aim(id, seasons),
                    ),
                  ),
                UnitsPart(aim: aim, deeds: deeds),
              ],
            ),
            if (_detail case final detail?) ...[
              ...peopleParts(
                detail,
                actions,
                onStudio: (studio) => openStudioFrom(context, ref, studio),
              ),
              ...shelfParts(detail, actions),
            ],
          ],
        ),
      ),
    );
  }

  Widget? _info(BuildContext context, DetailInfo info, DetailActions actions) {
    final detail = _detail;
    final rows = detail == null
        ? siteInfoRows(widget.view.site!)
        : mediaInfoRows(detail, info.kind);
    final makers = staffFolk(detail?.staff ?? const [], actions.openProfile);
    if (!InfoPanel.worthShowing(rows, makers)) return null;
    return InfoPanel(
      rows: rows,
      makers: makers,
      links: info.links,
      beside: infoSitsBeside(context),
      doorOf: detail == null ? null : infoDoors(context, ref, detail),
      onLink: actions.openLink,
    );
  }
}
