import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../detail/season_picker.dart';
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
import 'film_watch_progress.dart';

typedef FilmEngineFactory = PlaybackEngine Function(FilmLoader films);

final filmEngineProvider = Provider<FilmEngineFactory>(
  (ref) =>
      (films) => EmbedPlaybackEngine(pageOf: films.pages.pageOf),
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

  late int _shown = _place.season;

  late final FilmLoader _films = FilmLoader(
    gateway: ref.read(filmGatewayProvider),
    place: _place,
    episodes: () => ref.read(filmEpisodesProvider(_season).future),
  );

  SeasonArgs get _season => (series: _film.id, season: _place.season);

  void _play(int episode) => widget.onOpen(
    filmWatchRequest(
      FilmTargetDto(reference: _film, season: _shown, episode: episode),
      title: widget.request.title,
      coverUrl: widget.request.coverUrl,
      synopsis: widget.request.synopsis,
    ),
  );

  WatchShelf _shelf(FilmDetailDto? detail) {
    final watched = ref.watch(filmProgressProvider(_film)).value ?? const [];
    final seasons = detail?.seasons ?? const <FilmSeasonDto>[];
    return WatchShelf(
      progress: seasonProgress(watched, _place.season),
      onEpisode: () => ref.invalidate(filmProgressProvider(_film)),
      picker: detail == null || seasons.length < 2
          ? null
          : SeasonPicker<int>(
              top: Spacing.sm,
              options: filmSeasonOptions(detail),
              selected: _shown,
              onPicked: (season) => setState(() => _shown = season),
            ),
      away: _shown == _place.season
          ? null
          : FilmEpisodesSliver(
              season: (series: _film.id, season: _shown),
              watched: watched,
              art: _artOf(detail),
              onPlay: _play,
            ),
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
    final detail = series ? ref.watch(filmDetailProvider(_film)).value : null;
    final engine = ref.watch(filmEngineProvider);
    return WatchScreen(
      request: widget.request,
      loader: _films.loader,
      engineFactory: () => engine(_films),
      progress: FilmWatchProgress(ref.watch(filmGatewayProvider)),
      episodeInfos: filmInfos(episodes ?? const []),
      episodeArt: _artOf(detail),
      settings: ref.watch(currentSettingsProvider),
      shelf: _shelf(detail),
    );
  }
}
