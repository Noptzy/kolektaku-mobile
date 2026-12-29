import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/gateway_providers.dart';
import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/episodes.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../detail/episode_info_map.dart';
import '../watch/player/embed/embed_engine.dart';
import '../watch/player/playback_engine.dart';
import '../watch/watch_request.dart';
import '../watch/watch_screen.dart';
import 'film_loader.dart';
import 'film_providers.dart';
import 'film_watch_progress.dart';

typedef FilmEngineFactory = PlaybackEngine Function(FilmLoader films);

final filmEngineProvider = Provider<FilmEngineFactory>(
  (ref) =>
      (films) => EmbedPlaybackEngine(pageOf: films.pages.pageOf),
);

EpisodeInfos filmInfos(List<FilmEpisodeDto> episodes) => {
  for (final episode in episodes)
    episode.number.toDouble(): EpisodeInfoDto(
      number: episode.number.toDouble(),
      title: episode.title ?? '',
      thumbnailUrl: episode.thumbnailUrl,
    ),
};

class FilmWatchRoute extends ConsumerStatefulWidget {
  const FilmWatchRoute({super.key, required this.request});

  final WatchRequest request;

  @override
  ConsumerState<FilmWatchRoute> createState() => _FilmWatchRouteState();
}

class _FilmWatchRouteState extends ConsumerState<FilmWatchRoute> {
  FilmPlace get _place => widget.request.film!;

  SeasonArgs get _season =>
      (series: _place.reference.id, season: _place.season);

  late final FilmLoader _films = FilmLoader(
    gateway: ref.read(filmGatewayProvider),
    place: _place,
    episodes: () => ref.read(filmEpisodesProvider(_season).future),
  );

  @override
  Widget build(BuildContext context) {
    final series = _place.reference.kind == FilmKindDto.series;
    final episodes = series
        ? ref.watch(filmEpisodesProvider(_season)).value
        : null;
    final engine = ref.watch(filmEngineProvider);
    return WatchScreen(
      request: widget.request,
      loader: _films.loader,
      engineFactory: () => engine(_films),
      progress: FilmWatchProgress(ref.watch(filmGatewayProvider)),
      episodeInfos: filmInfos(episodes ?? const []),
      settings: ref.watch(currentSettingsProvider),
    );
  }
}
