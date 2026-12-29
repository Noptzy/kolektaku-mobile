import '../../data/gateways/film_gateway.dart';
import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/stream.dart';
import '../watch/episode_loader.dart';
import '../watch/player/embed/embed_web_view.dart';
import '../watch/watch_request.dart';

const filmSource = 'film';

FilmTargetDto filmTarget(FilmPlace place, double episode) {
  final movie = place.reference.kind == FilmKindDto.movie;
  return FilmTargetDto(
    reference: place.reference,
    season: movie ? 0 : place.season,
    episode: movie ? 0 : episode.round(),
  );
}

class FilmLoader {
  FilmLoader({
    required this.gateway,
    required this.place,
    required this.episodes,
  });

  final FilmGateway gateway;
  final FilmPlace place;
  final Future<List<FilmEpisodeDto>> Function() episodes;
  final Map<String, EmbedPage> _pages = {};

  EmbedPage? pageOf(String url) => _pages[url];

  late final EpisodeLoader loader = EpisodeLoader(
    open: _open,
    resolve: _resolve,
    units: _units,
    maxSources: 2,
  );

  UnitDto _unit(int number) => UnitDto(
    id: '$number',
    number: number.toDouble(),
    label: 'Episode $number',
  );

  Future<PlaybackDto> _open({
    required MediaRefDto reference,
    required double episode,
    String? preferred,
    required List<String> exclude,
    String? audio,
  }) async {
    if (exclude.isNotEmpty) throw StateError('films have one source');
    return PlaybackDto(
      source: filmSource,
      item: reference.item,
      unit: _unit(episode.round()),
      servers: const [ServerDto(id: filmSource, label: 'Otomatis')],
      audioOptions: const [],
    );
  }

  Future<ResolvedStream> _resolve({
    required String source,
    required String episodeId,
    required String server,
  }) async {
    final playback = await gateway.open(
      filmTarget(place, double.parse(episodeId)),
    );
    final url = '$filmSource:$episodeId';
    _pages[url] = (
      html: playback.html,
      allowedHost: playback.allowedHost,
      frameScript: playback.frameScript,
    );
    return ResolvedStream(
      set: StreamSetDto(
        sources: [
          StreamSourceDto(
            url: url,
            kind: 'embed',
            quality: 0,
            label: 'Otomatis',
            isDefault: true,
          ),
        ],
        headers: const [],
        subtitles: playback.subtitles,
        skips: const [],
      ),
      headers: const {},
    );
  }

  Future<UnitsDto> _units({
    required MediaRefDto reference,
    String? source,
  }) async {
    final series = place.reference.kind == FilmKindDto.series;
    return UnitsDto(
      source: filmSource,
      item: reference.item,
      units: [
        if (series)
          for (final episode in await episodes()) _unit(episode.number),
      ],
    );
  }
}
