import '../../platform/stream_resolver.dart';
import '../../src/rust/dto/stream.dart';
import 'player/playback_engine.dart';
import 'player/retry_plan.dart';

class LoadedEpisode {
  const LoadedEpisode({
    required this.playback,
    required this.stream,
    required this.serverId,
    this.switchedFrom,
    this.release,
    this.engine,
    this.fallsBack = false,
  });

  final PlaybackDto playback;
  final ResolvedStream stream;
  final String serverId;
  final String? switchedFrom;
  final Future<void> Function()? release;
  final PlaybackEngine Function()? engine;
  final bool fallsBack;

  LoadedEpisode switched(String from) => LoadedEpisode(
    playback: playback,
    stream: stream,
    serverId: serverId,
    switchedFrom: from,
    release: release,
    engine: engine,
    fallsBack: fallsBack,
  );

  RetryPlan get retry {
    if (release != null) return RetryPlan.torrent;
    if (fallsBack) return RetryPlan.brief;
    final embedded = stream.set.sources.any((source) => source.kind == 'embed');
    return embedded ? RetryPlan.patient : RetryPlan.once;
  }
}
