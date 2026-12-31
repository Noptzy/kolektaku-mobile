import '../../../core/ttl_cache.dart';
import '../../../platform/stream_resolver.dart';
import '../../../src/rust/api/play.dart' as core;
import '../../../src/rust/dto/embed.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../../../src/rust/dto/stream.dart';
import '../episode_cache.dart';
import '../episode_loader.dart';
import '../player/embed/embed_engine.dart';
import '../player/embed/embed_stream.dart';
import '../player/playback_engine.dart';
import 'quick_source.dart';

const _patience = Duration(seconds: 18);
const _troubleLifetime = Duration(minutes: 20);
const _dub = 'dub';
const _servers = [
  ServerDto(id: 'sub', label: 'Sub', variant: 'sub'),
  ServerDto(id: _dub, label: 'Dub', variant: _dub),
];

typedef OpenQuick = Future<EmbedPlaybackDto> Function({
  required MediaRefDto reference,
  required double episode,
  required bool dubbed,
});

typedef QuickEngine = PlaybackEngine Function(EmbedPages pages);

PlaybackEngine _embedEngine(EmbedPages pages) =>
    EmbedPlaybackEngine(pageOf: pages.pageOf, patience: _patience);

bool _original() => false;

class QuickEpisodeLoader extends EpisodeLoader {
  QuickEpisodeLoader({
    required this.rest,
    required this.wanted,
    required this.counted,
    OpenQuick? open,
    this.dubbed = _original,
    this.engine = _embedEngine,
    TtlCache<String, bool>? troubled,
  }) : _openQuick = open ?? core.openQuickEpisode,
       _troubled = troubled ?? _sharedTrouble;

  static final TtlCache<String, bool> _sharedTrouble = TtlCache(
    lifetime: _troubleLifetime,
  );

  final EpisodeLoader rest;
  final bool Function() wanted;
  final Future<List<UnitDto>> Function() counted;
  final bool Function() dubbed;
  final QuickEngine engine;
  final OpenQuick _openQuick;
  final TtlCache<String, bool> _troubled;
  final EmbedPages _pages = EmbedPages();

  bool _suits(MediaRefDto reference, double episode) =>
      reference.kind == MediaRefKind.catalog &&
      episode >= 1 &&
      episode == episode.roundToDouble();

  @override
  Future<LoadedEpisode> load(
    MediaRefDto reference,
    double episode, {
    String? preferred,
    List<String> exclude = const [],
    String? audio,
  }) async {
    final key = EpisodeCache.reference(reference);
    final failed = exclude.contains(quickSource);
    final asked = preferred == quickSource;
    if (failed) _troubled.put(key, true);
    final byDefault =
        preferred == null &&
        audio == null &&
        wanted() &&
        _troubled.get(key) == null;
    if (!failed && (asked || byDefault) && _suits(reference, episode)) {
      try {
        return await _quick(reference, episode, dubbed: dubbed());
      } on Object {
        _troubled.put(key, true);
      }
    }
    try {
      final loaded = await rest.load(
        reference,
        episode,
        preferred: asked ? null : preferred,
        exclude: [
          for (final source in exclude)
            if (source != quickSource) source,
        ],
        audio: audio,
      );
      return failed ? loaded.switched(quickSource) : loaded;
    } on Object {
      _troubled.remove(key);
      rethrow;
    }
  }

  Future<LoadedEpisode> _quick(
    MediaRefDto reference,
    double episode, {
    required bool dubbed,
  }) async {
    final stream = await _stream(reference, episode, dubbed: dubbed);
    return LoadedEpisode(
      playback: PlaybackDto(
        source: quickSource,
        item: '${reference.id}',
        unit: UnitDto(
          id: '${episode.round()}',
          number: episode,
          label: 'Episode ${episode.round()}',
        ),
        servers: _servers,
        audioOptions: const [],
      ),
      stream: stream,
      serverId: dubbed ? _dub : _servers.first.id,
      engine: () => engine(_pages),
      fallsBack: true,
    );
  }

  Future<ResolvedStream> _stream(
    MediaRefDto reference,
    double episode, {
    required bool dubbed,
  }) async {
    final playback = await _openQuick(
      reference: reference,
      episode: episode,
      dubbed: dubbed,
    );
    final voice = dubbed ? _dub : _servers.first.id;
    return _pages.keep(
      '$quickSource:${reference.id}:${episode.round()}:$voice',
      playback,
    );
  }

  MediaRefDto _referenceOf(LoadedEpisode loaded) => MediaRefDto(
    kind: MediaRefKind.catalog,
    id: BigInt.parse(loaded.playback.item),
    source: '',
    item: '',
  );

  @override
  Future<LoadedEpisode> useServer(LoadedEpisode loaded, String serverId) =>
      loaded.playback.source == quickSource
      ? _quick(
          _referenceOf(loaded),
          loaded.playback.unit.number,
          dubbed: serverId == _dub,
        )
      : rest.useServer(loaded, serverId);

  @override
  Future<ResolvedStream> refresh(LoadedEpisode loaded) =>
      loaded.playback.source == quickSource
      ? _stream(
          _referenceOf(loaded),
          loaded.playback.unit.number,
          dubbed: loaded.serverId == _dub,
        )
      : rest.refresh(loaded);

  @override
  Future<List<UnitDto>> unitsOrEmpty(
    MediaRefDto reference, {
    String? source,
  }) async {
    final quick = source == quickSource;
    if (quick || (source == null && wanted())) {
      final units = await _countedOrEmpty();
      if (units.isNotEmpty) return units;
    }
    return rest.unitsOrEmpty(reference, source: quick ? null : source);
  }

  Future<List<UnitDto>> _countedOrEmpty() async {
    try {
      return await counted();
    } on Object {
      return const [];
    }
  }
}
