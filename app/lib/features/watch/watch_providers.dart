import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'episode_loader.dart';
import 'player/device_engine.dart';
import 'player/playback_engine.dart';
import 'watch_progress.dart';

typedef EngineFactory = PlaybackEngine Function();

final playbackEngineProvider = Provider<EngineFactory>(
  (ref) => devicePlaybackEngine,
);

final episodeLoaderProvider = Provider<EpisodeLoader>((ref) => EpisodeLoader());

final watchProgressProvider = Provider<WatchProgress>(
  (ref) => const CoreWatchProgress(),
);
