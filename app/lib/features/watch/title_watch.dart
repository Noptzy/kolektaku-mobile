import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/connectivity_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../data/providers/source_providers.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/settings.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/page_tones.dart';
import '../../widgets/season_carousel/season_carousel.dart';
import '../detail/detail_providers.dart';
import '../detail/detail_request.dart';
import '../detail/detail_units.dart';
import '../detail/episode_info_map.dart';
import '../detail/source_names.dart';
import '../detail/title_seasons.dart';
import 'episode_loader.dart';
import 'quick/quick_episode_loader.dart';
import 'quick/quick_source.dart';
import 'title_season_sliver.dart';
import 'title_shelf.dart';
import 'watch_providers.dart';
import 'watch_request.dart';
import 'watch_screen.dart';
import 'watch_shelf.dart';

class TitleWatch extends ConsumerStatefulWidget {
  const TitleWatch({super.key, required this.request, required this.onOpen});

  final WatchRequest request;
  final ValueChanged<WatchRequest> onOpen;

  @override
  ConsumerState<TitleWatch> createState() => _TitleWatchState();
}

class _TitleWatchState extends ConsumerState<TitleWatch> {
  WatchRequest get _request => widget.request;

  late final DetailRequest _playing = DetailRequest(
    kind: _request.kind,
    reference: _request.reference,
  );
  late final _detail = detailProvider(_playing);
  final List<DetailRequest> _visited = [];
  MediaSummaryDto? _shown;

  late final EpisodeLoader _loader = _loaderFor(
    ProviderScope.containerOf(context, listen: false),
    _playing,
  );

  static EpisodeLoader _loaderFor(
    ProviderContainer store,
    DetailRequest playing,
  ) {
    final detail = detailProvider(playing);
    return QuickEpisodeLoader(
      rest: store.read(episodeLoaderProvider),
      wanted: () =>
          store.read(quickAnimeProvider) &&
          !hasManualSource(store.read(detail).value),
      dubbed: () =>
          store.read(currentSettingsProvider).voice == VoiceLanguageDto.english,
      counted: () async =>
          quickUnitsOf(await store.read(detail.future), playing.kind)?.units ??
          const [],
    );
  }

  void _browse(MediaSummaryDto season) {
    final request = DetailRequest.catalog(season);
    setState(() {
      _shown = season;
      if (!_visited.contains(request)) _visited.add(request);
    });
  }

  WatchShelf _shelf(DetailViewDto? view) {
    final playing = view?.catalog?.detail;
    final seasons = titleSeasons([
      ?playing,
      for (final request in _visited)
        ?ref.watch(detailProvider(request)).value?.catalog?.detail,
    ], known: ref.watch(seasonChainProvider(_playing)).value ?? const []);
    final shown = _shown;
    final away = shown != null && shown.id != playing?.summary.id;
    return titleShelf(
      context,
      ref,
      _playing,
      view,
      shownCount: away ? shown.unitCount : null,
      picker: playing == null || seasons.length < 2
          ? null
          : SeasonCarousel<BigInt>(
              options: titleSeasonOptions(seasons),
              selected: shown?.id ?? playing.summary.id,
              onPicked: (id) =>
                  _browse(seasons.firstWhere((season) => season.id == id)),
            ),
      away: away
          ? TitleSeasonSliver(
              key: ValueKey(shown.id),
              season: DetailRequest.catalog(shown),
              onOpen: widget.onOpen,
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final names = sourceNamesOf(
      ref.watch(sourceStatusProvider).value ?? const [],
      _request.kind,
    );
    final detail = ref.watch(_detail).value;
    return PageTones(
      coverUrl: _request.coverUrl,
      child: WatchScreen(
        request: _request,
        loader: _loader,
        engineFactory: ref.watch(playbackEngineProvider),
        progress: ref.watch(watchProgressProvider),
        episodeInfos: episodeInfosOf(detail),
        episodeArt: artOf(detail),
        settings: ref.watch(currentSettingsProvider),
        sourceNames: names.labels,
        sourceSummaries: names.summaries,
        linkedSources: [
          if (detail != null)
            for (final link in pickableLinks(ref, detail, _request.kind))
              link.source,
        ],
        shelf: _shelf(detail),
        online: ref.watch(platformOnlineProvider).value ?? true,
      ),
    );
  }
}
