import '../../data/gateways/film_gateway.dart';
import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/stream.dart';
import '../watch/episode_loader.dart';
import '../watch/player/embed/embed_stream.dart';
import '../watch/player/embed/embed_web_view.dart';
import '../watch/player/spoken_language.dart';
import '../watch/watch_request.dart';
import 'film_turns.dart';

const filmSource = 'film';
const filmDub = 'Cari dub Inggris';
const _dubServer = 'dub';
const _dubTurn = 1;
const _dubLanguage = 'en';
const _languageWait = Duration(milliseconds: 600);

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
    Future<String?> Function()? original,
    FilmTurns? turns,
  }) : spoken = SpokenLanguage(original: original),
       _turns = turns ?? FilmTurns.shared;

  final FilmGateway gateway;
  final FilmPlace place;
  final Future<List<FilmEpisodeDto>> Function() episodes;
  final SpokenLanguage spoken;
  final EmbedPages pages = EmbedPages();
  final FilmTurns _turns;
  final Set<String> _asked = {};
  bool _dubbed = false;

  late final EpisodeLoader loader = EpisodeLoader(
    open: _open,
    resolve: _resolve,
    units: _units,
    maxSources: 2,
  );

  EmbedPage? pageOf(String url) {
    final dubbed = url.startsWith('$_dubServer:');
    if (dubbed != _dubbed) spoken.pick(dubbed ? _dubLanguage : null);
    _dubbed = dubbed;
    return pages.pageOf(url);
  }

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
    final language = await spoken.originalWithin(_languageWait);
    final dub = language == _dubLanguage ? null : audio;
    return PlaybackDto(
      source: filmSource,
      item: reference.item,
      unit: _unit(episode.round()),
      servers: [
        ServerDto(id: dub == null ? filmSource : _dubServer, label: 'Otomatis'),
      ],
      audio: dub,
      audioOptions: [if (language != _dubLanguage) filmDub],
    );
  }

  Future<ResolvedStream> _resolve({
    required String source,
    required String episodeId,
    required String server,
  }) async {
    final turn = server == _dubServer
        ? _dubTurn
        : _turns.next(again: !_asked.add(episodeId));
    final target = filmTarget(place, double.parse(episodeId));
    final playback = await gateway.open(target, turn);
    return pages.keep(
      '$server:$episodeId',
      playback,
      spare: () => gateway.subtitles(target),
      versions: (language, shown) =>
          gateway.subtitleVersions(target, language, shown),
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
