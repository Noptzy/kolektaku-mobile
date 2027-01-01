import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'kit_snapshot.dart';
import 'playback_engine.dart';
import 'start_guard.dart';
import 'video_quality.dart';

Player _newPlayer() {
  MediaKit.ensureInitialized();
  return Player();
}

class KitPlaybackEngine implements PlaybackEngine, LiveQualities {
  KitPlaybackEngine() {
    _controller = VideoController(_player);
    final stream = _player.stream;
    _watching = [
      stream.position.listen((_) => _publish()),
      stream.playing.listen((_) => _publish()),
      stream.buffering.listen((_) => _publish()),
      stream.duration.listen((_) => _publish()),
      stream.buffer.listen((_) => _publish()),
      stream.rate.listen((_) => _publish()),
      stream.tracks.listen((tracks) => _heard(tracks.video)),
      stream.error.listen(_hearError),
    ];
  }

  final Player _player = _newPlayer();
  late final VideoController _controller;
  late final List<StreamSubscription<Object?>> _watching;
  final ValueNotifier<PlaybackSnapshot> _snapshot = ValueNotifier(
    const PlaybackSnapshot(),
  );
  final ValueNotifier<List<VideoQuality>> _qualities = ValueNotifier(const []);
  String? _failure;
  int _opened = 0;
  bool _seeked = false;
  bool _disposed = false;

  @override
  ValueListenable<PlaybackSnapshot> get snapshot => _snapshot;

  @override
  ValueListenable<List<VideoQuality>> get liveQualities => _qualities;

  @override
  Widget get view => Video(
    controller: _controller,
    controls: NoVideoControls,
    wakelock: false,
    pauseUponEnteringBackgroundMode: false,
    subtitleViewConfiguration: const SubtitleViewConfiguration(visible: false),
  );

  void _publish() {
    if (_disposed) return;
    _snapshot.value = snapshotOf(_player.state, failure: _failure);
  }

  void _heard(List<VideoTrack> tracks) {
    if (!_disposed) _qualities.value = qualitiesOf(tracks);
  }

  void _hearError(String message) {
    if (!stopsPlayback(message, length: _player.state.duration)) return;
    _failure = message;
    _publish();
  }

  @override
  Future<void> open(
    PlayableSource source, {
    Duration start = Duration.zero,
  }) async {
    final turn = ++_opened;
    _failure = null;
    _seeked = false;
    _qualities.value = const [];
    await _player.open(
      Media(source.url, httpHeaders: source.headers, start: start),
    );
    _publish();
    unawaited(
      holdStart(
        start: start,
        position: () => _player.state.position,
        seek: _player.seek,
        active: () => !_disposed && turn == _opened && !_seeked,
      ),
    );
  }

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seekTo(Duration position) {
    _seeked = true;
    return _player.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) => _player.setRate(speed);

  @override
  Future<List<VideoQuality>> qualities() async => _qualities.value;

  @override
  Future<void> selectQuality(String? id) =>
      _player.setVideoTrack(trackFor(id, _player.state.tracks.video));

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final one in _watching) {
      await one.cancel();
    }
    await _player.dispose();
    _snapshot.dispose();
    _qualities.dispose();
  }
}
