import 'package:media_kit/media_kit.dart';

import 'playback_engine.dart';
import 'video_quality.dart';

const _fatal = ['Failed to open', 'Failed to recognize file format'];

bool stopsPlayback(String message, {required Duration length}) =>
    length == Duration.zero && _fatal.any(message.startsWith);

PlaybackSnapshot snapshotOf(PlayerState state, {String? failure}) =>
    PlaybackSnapshot(
      position: state.position,
      duration: state.duration,
      playing: state.playing && failure == null,
      buffering: state.buffering && failure == null,
      speed: state.rate,
      loaded: state.buffer,
      failure: failure,
    );

List<VideoQuality> qualitiesOf(Iterable<VideoTrack> tracks) => qualityChoices([
  for (final track in tracks)
    (id: track.id, height: track.h, bitrate: track.bitrate),
]);

VideoTrack trackFor(String? id, Iterable<VideoTrack> tracks) {
  for (final track in tracks) {
    if (track.id == id) return track;
  }
  return VideoTrack.auto();
}
