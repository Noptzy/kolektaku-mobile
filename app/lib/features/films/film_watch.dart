import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../data/providers/connectivity_providers.dart';
import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/page_tones.dart';
import '../../widgets/season_carousel/season_carousel.dart';
import '../watch/player/embed/embed_engine.dart';
import '../watch/player/playback_engine.dart';
import '../watch/watch_request.dart';
import '../watch/watch_screen.dart';
import '../watch/watch_shelf.dart';
import 'film_episodes_sliver.dart';
import 'film_info.dart';
import 'film_loader.dart';
import 'film_progress.dart';
import 'film_providers.dart';
import 'film_shelf.dart';
import 'film_watch_progress.dart';

typedef FilmEngineFactory = PlaybackEngine Function(FilmLoader films);

final filmEngineProvider = Provider<FilmEngineFactory>(
  (ref) =>
      (films) => EmbedPlaybackEngine(
        pageOf: films.pageOf,
        versionsOf: films.pages.versionsOf,
        spoken: films.spoken,
      ),
);

class FilmWatch extends ConsumerStatefulWidget {
  const FilmWatch({super.key, required this.request, required this.onOpen});

  final WatchRequest request;
  final ValueChanged<WatchRequest> onOpen;

  @override
  ConsumerState<FilmWatch> createState() => _FilmWatchState();
}

class _FilmWatchState extends ConsumerState<FilmWatch> {
  FilmPlace get _place => widget.request.film!;

  FilmRefDto get _film => _place.reference;

  @override
  void initState() {
    super.initState();
    _films.spoken.onMissing = _tellNoDub;
  }

  void _tellNoDub() {
    if (!mounted) return;
    ShadToaster.of(context)
        .show(const ShadToast(description: Text('Dub Inggris tidak ada.')));
  }

  late int _shown = _place.season;

  late final SeasonArgs _season = (series: _film.id, season: _place.season);

  late final FilmLoader _films = _loaderFor(
    ProviderScope.containerOf(context, listen: false),
    _place,
    _season,
  );

  static FilmLoader _loaderFor(
    ProviderContainer store,
    FilmPlace place,
    SeasonArgs season,
  ) => FilmLoader(
    gateway: store.read(filmGatewayProvider),
    place: place,
    episodes: () => store.read(filmEpisodesProvider(season).future),
    original: () async {
      final detail = filmDetailProvider(place.reference).future;
      return (await store.read(detail)).facts.language;
    },
  );

  void _play(int episode) => widget.onOpen(
    filmWatchRequest(
      FilmTargetDto(reference: _film, season: _shown, episode: episode),
      title: widget.request.title,
      coverUrl: widget.request.coverUrl,
      synopsis: widget.request.synopsis,
    ),
  );

  WatchShelf _shelf(FilmDetailDto? detail, List<FilmEpisodeDto> episodes) {
    final watched = ref.watch(filmProgressProvider(_film)).value ?? const [];
    final seasons = detail?.seasons ?? const <FilmSeasonDto>[];
    final away = _shown != _place.season;
    return filmShelf(
      context,
      ref,
      film: _film,
      season: _place.season,
      detail: detail,
      watched: watched,
      episodes: episodes,
      shownCount: away
          ? seasons
                .where((one) => one.number == _shown)
                .firstOrNull
                ?.episodeCount
          : null,
      picker: detail == null || seasons.length < 2
          ? null
          : SeasonCarousel<int>(
              options: filmSeasonOptions(detail),
              selected: _shown,
              onPicked: (season) => setState(() => _shown = season),
            ),
      away: away
          ? FilmEpisodesSliver(
              season: (series: _film.id, season: _shown),
              watched: watched,
              art: _artOf(detail),
              onPlay: _play,
            )
          : null,
    );
  }

  String? _artOf(FilmDetailDto? detail) =>
      detail?.backdropUrl ?? widget.request.coverUrl;

  @override
  Widget build(BuildContext context) {
    final series = _film.kind == FilmKindDto.series;
    final episodes = series
        ? ref.watch(filmEpisodesProvider(_season)).value
        : null;
    final detail = ref.watch(filmDetailProvider(_film)).value;
    final engine = ref.watch(filmEngineProvider);
    return PageTones(
      coverUrl: widget.request.coverUrl,
      child: WatchScreen(
        request: widget.request,
        loader: _films.loader,
        engineFactory: () => engine(_films),
        progress: FilmWatchProgress(ref.watch(filmGatewayProvider)),
        episodeInfos: filmInfos(episodes ?? const []),
        episodeArt: _artOf(detail),
        settings: ref.watch(currentSettingsProvider),
        shelf: _shelf(detail, episodes ?? const []),
        online: ref.watch(platformOnlineProvider).value ?? true,
      ),
    );
  }
}
