import '../../platform/device_kind.dart';
import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/downloads.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../src/rust/dto/stream.dart';
import 'episode_loader.dart';
import 'local_cues.dart';

const localSource = 'local';
const localSourceName = 'Unduhan';
String get _fileLabel => 'File di $deviceName';

Never _online() => throw StateError('a download plays without the network');

String _episodeLabel(double episode) => episode == episode.roundToDouble()
    ? 'Episode ${episode.toInt()}'
    : 'Episode $episode';

UnitDto localUnitOf(DownloadDto job) => UnitDto(
  id: '${job.id}',
  number: job.target.episode,
  label: _episodeLabel(job.target.episode),
);

class LocalEpisodeLoader extends EpisodeLoader {
  LocalEpisodeLoader({required List<DownloadDto> downloads, required this.cues})
    : downloads = [
        for (final job in downloads)
          if (job.phase == DownloadPhaseDto.done && job.filePath != null) job,
      ]..sort((a, b) => a.target.episode.compareTo(b.target.episode)),
      super(
        open: ({
          required reference,
          required episode,
          preferred,
          required exclude,
          audio,
        }) async => _online(),
        resolve: ({
          required source,
          required episodeId,
          required server,
        }) async => _online(),
        units: ({required reference, source}) async => _online(),
      );

  final List<DownloadDto> downloads;
  final LocalCueBook cues;

  DownloadDto? find(double episode) {
    for (final job in downloads) {
      if (job.target.episode == episode) return job;
    }
    return null;
  }

  @override
  Future<LoadedEpisode> load(
    MediaRefDto reference,
    double episode, {
    String? preferred,
    List<String> exclude = const [],
    String? audio,
  }) async {
    final job = find(episode);
    if (job == null) throw StateError('this episode was not downloaded');
    final tracks = await cues.tracksOf(job);
    final set = StreamSetDto(
      sources: [
        StreamSourceDto(
          url: job.filePath!,
          kind: 'file',
          quality: 0,
          label: _fileLabel,
          isDefault: true,
        ),
      ],
      headers: const [],
      subtitles: cues.subtitlesOf(job, tracks),
      skips: job.skips,
    );
    return LoadedEpisode(
      playback: PlaybackDto(
        source: localSource,
        item: '${job.id}',
        unit: localUnitOf(job),
        servers: [ServerDto(id: localSource, label: _fileLabel)],
        audioOptions: const [],
      ),
      stream: ResolvedStream(set: set, headers: const {}),
      serverId: localSource,
    );
  }

  @override
  Future<List<UnitDto>> unitsOrEmpty(
    MediaRefDto reference, {
    String? source,
  }) async => [for (final job in downloads) localUnitOf(job)];

  @override
  Future<LoadedEpisode> useServer(
    LoadedEpisode loaded,
    String serverId,
  ) async => loaded;

  @override
  Future<ResolvedStream> refresh(LoadedEpisode loaded) async => loaded.stream;
}
