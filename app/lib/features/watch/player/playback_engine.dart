import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'video_quality.dart';

class PlayableSource {
  const PlayableSource({required this.url, this.headers = const {}});

  final String url;
  final Map<String, String> headers;
}

class PlaybackSnapshot {
  const PlaybackSnapshot({
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.playing = false,
    this.buffering = false,
    this.speed = 1.0,
    this.failure,
  });

  final Duration position;
  final Duration duration;
  final bool playing;
  final bool buffering;
  final double speed;
  final String? failure;

  double get fraction {
    if (duration.inMilliseconds <= 0) return 0;
    final value = position.inMilliseconds / duration.inMilliseconds;
    return value.clamp(0.0, 1.0);
  }
}

abstract interface class LiveQualities {
  ValueListenable<List<VideoQuality>> get liveQualities;
}

abstract interface class LiveSubtitles {
  ValueListenable<List<SubtitleDto>> get liveSubtitles;

  Future<List<CueDto>> linesOf(String url);
}

abstract class PlaybackEngine {
  ValueListenable<PlaybackSnapshot> get snapshot;

  Widget get view;

  Future<void> open(PlayableSource source, {Duration start = Duration.zero});

  Future<void> play();

  Future<void> pause();

  Future<void> seekTo(Duration position);

  Future<void> setSpeed(double speed);

  Future<List<VideoQuality>> qualities() async => const [];

  Future<void> selectQuality(String? id) async {}

  Future<void> dispose();
}

ValueListenable<List<VideoQuality>>? liveQualitiesOf(PlaybackEngine engine) =>
    engine is LiveQualities ? (engine as LiveQualities).liveQualities : null;

ValueListenable<List<SubtitleDto>>? liveSubtitlesOf(PlaybackEngine engine) =>
    engine is LiveSubtitles ? (engine as LiveSubtitles).liveSubtitles : null;

Future<List<VideoQuality>> qualitiesOrNone(PlaybackEngine engine) async {
  try {
    return await engine.qualities();
  } on Object {
    return const [];
  }
}
