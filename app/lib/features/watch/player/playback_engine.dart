import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../src/rust/dto/cues.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'spoken_language.dart';
import 'video_quality.dart';

export 'spoken_language.dart' show HeardVoice, SpokenLanguage;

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
    this.loaded = Duration.zero,
    this.failure,
  });

  final Duration position;
  final Duration duration;
  final bool playing;
  final bool buffering;
  final double speed;
  final Duration loaded;
  final String? failure;

  double get fraction => _shareOf(position);

  double get loadedFraction => _shareOf(loaded);

  double _shareOf(Duration part) => duration.inMilliseconds <= 0
      ? 0
      : (part.inMilliseconds / duration.inMilliseconds).clamp(0.0, 1.0);
}

Duration loadedUpTo(Duration at, Iterable<(Duration, Duration)> parts) {
  var end = Duration.zero;
  for (final (from, to) in parts) {
    if (from <= at && to >= at && to > end) end = to;
  }
  return end;
}

abstract interface class LiveQualities {
  ValueListenable<List<VideoQuality>> get liveQualities;
}

abstract interface class LiveSubtitles {
  ValueListenable<Map<String, Duration>> get heardShifts;

  ValueListenable<List<SubtitleDto>> get liveSubtitles;

  Future<List<CueDto>> linesOf(String url);

  ValueListenable<Map<String, List<CueDto>>> get betterLines;

  void follow(String url, List<CueDto> lines, String? language);
}

abstract interface class LiveVoices {
  ValueListenable<List<HeardVoice>> get liveVoices;

  void pickVoice(String language);
}

abstract interface class PictureLightControl {
  ValueListenable<bool> get deepColor;

  void setLight(PictureLightDto light);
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

ValueListenable<Map<String, Duration>>? heardShiftsOf(PlaybackEngine engine) =>
    engine is LiveSubtitles ? (engine as LiveSubtitles).heardShifts : null;

ValueListenable<Map<String, List<CueDto>>>? betterLinesOf(
  PlaybackEngine engine,
) => engine is LiveSubtitles ? (engine as LiveSubtitles).betterLines : null;

void Function(SubtitleDto track, List<CueDto> lines)? followOn(
  PlaybackEngine engine,
) => engine is LiveSubtitles
    ? (track, lines) =>
          (engine as LiveSubtitles).follow(track.url, lines, track.language)
    : null;

LiveVoices? voicesOf(PlaybackEngine engine) =>
    engine is LiveVoices ? engine as LiveVoices : null;

PictureLightControl? lightControlOf(PlaybackEngine engine) =>
    engine is PictureLightControl ? engine as PictureLightControl : null;

Future<List<VideoQuality>> qualitiesOrNone(PlaybackEngine engine) async {
  try {
    return await engine.qualities();
  } on Object {
    return const [];
  }
}
