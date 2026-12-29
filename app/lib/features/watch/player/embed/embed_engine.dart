import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../../../src/rust/dto/cues.dart';
import '../../../../src/rust/dto/stream_extras.dart';
import '../playback_engine.dart';
import '../video_quality.dart';
import 'embed_clock.dart';
import 'embed_event.dart';
import 'embed_frames.dart';
import 'embed_subtitles.dart';
import 'embed_web_view.dart';

const embedFailure = 'Judul ini belum bisa diputar. Coba lagi sebentar lagi.';
const _tick = Duration(milliseconds: 250);
const _nearTarget = Duration(seconds: 3);

class EmbedPlaybackEngine
    implements PlaybackEngine, LiveQualities, LiveSubtitles {
  EmbedPlaybackEngine({
    required this.pageOf,
    EmbedSurface surface = embedWebView,
    this.patience = const Duration(seconds: 25),
    DateTime Function()? now,
  }) : _clock = EmbedClock(now: now) {
    _frames = EmbedFrames(surface: surface, onEvent: _hear, onBroken: _fail);
  }

  final EmbedPage? Function(String url) pageOf;
  final Duration patience;
  final EmbedClock _clock;
  late final EmbedFrames _frames;
  late final EmbedSubtitles _subtitles = EmbedSubtitles(
    ask: (label) => unawaited(_frames.link?.subtitle(label)),
  );
  final ValueNotifier<PlaybackSnapshot> _snapshot = ValueNotifier(
    const PlaybackSnapshot(),
  );
  final ValueNotifier<List<VideoQuality>> _qualities = ValueNotifier(const []);
  Duration _length = Duration.zero;
  Duration? _target;
  double _speed = 1;
  bool _started = false;
  bool _disposed = false;
  Timer? _ticker;
  Timer? _deadline;

  @override
  ValueListenable<PlaybackSnapshot> get snapshot => _snapshot;

  @override
  ValueListenable<List<VideoQuality>> get liveQualities => _qualities;

  @override
  ValueListenable<List<SubtitleDto>> get liveSubtitles => _subtitles.tracks;

  @override
  Future<List<CueDto>> linesOf(String url) => _subtitles.read(url);

  @override
  Widget get view => _frames.view;

  @override
  Future<void> open(
    PlayableSource source, {
    Duration start = Duration.zero,
  }) async {
    final page = pageOf(source.url);
    if (page == null) return _fail();
    _started = false;
    _target = null;
    _qualities.value = const [];
    _clock
      ..stop()
      ..hear(start);
    _deadline?.cancel();
    _deadline = Timer(patience, _fail);
    _subtitles.reset();
    final link = _frames.show(page);
    _publish();
    unawaited(link.open(start));
  }

  void _hear(EmbedEvent event) {
    if (event.length > Duration.zero) _length = event.length;
    switch (event.signal) {
      case EmbedSignal.ready:
        return;
      case EmbedSignal.play:
        _begin();
      case EmbedSignal.pause:
        _clock.stop();
        _ticker?.cancel();
      case EmbedSignal.seeked:
        _target = null;
        _clock.hear(event.at);
      case EmbedSignal.time:
        if (_isStale(event.at)) return;
        _target = null;
        _clock.hear(event.at);
        final moving = _frames.link?.motion.advances(event.at) ?? false;
        if (moving && !_clock.running) _begin();
      case EmbedSignal.ended:
        _clock
          ..stop()
          ..hear(_length);
        _ticker?.cancel();
      case EmbedSignal.qualities:
        _qualities.value = qualitiesOfHeights(event.heights);
      case EmbedSignal.tracks:
        _subtitles.list(event.tracks);
        return;
      case EmbedSignal.lines:
        _subtitles.hear(event.lines);
        return;
      case EmbedSignal.error:
        return _fail();
    }
    _publish();
  }

  void _begin() {
    _started = true;
    if (_speed != 1) unawaited(_frames.link?.speed(_speed));
    _deadline?.cancel();
    _clock.start();
    _ticker?.cancel();
    _ticker = Timer.periodic(_tick, (_) => _beat());
  }

  void _beat() => _clock.silentFor(patience) ? _fail() : _publish();

  bool _isStale(Duration at) =>
      _target != null && (at - _target!).abs() > _nearTarget;

  void _publish() {
    if (_disposed) return;
    final target = _target;
    _snapshot.value = PlaybackSnapshot(
      position: target ?? _clock.position,
      duration: _length,
      playing: _clock.running,
      speed: _speed,
      buffering: !_started || target != null || _clock.stalled,
    );
  }

  void _fail() {
    if (_disposed) return;
    _deadline?.cancel();
    _ticker?.cancel();
    _clock.stop();
    _snapshot.value = PlaybackSnapshot(
      position: _clock.position,
      duration: _length,
      failure: embedFailure,
    );
  }

  @override
  Future<void> play() async => _frames.link?.play();

  @override
  Future<void> pause() async => _frames.link?.pause();

  @override
  Future<void> seekTo(Duration position) async {
    _target = position;
    _publish();
    await _frames.link?.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    _clock.run(speed);
    _publish();
    if (_started) await _frames.link?.speed(speed);
  }

  @override
  Future<List<VideoQuality>> qualities() async => _qualities.value;

  @override
  Future<void> selectQuality(String? id) async => _frames.link?.quality(id);

  @override
  Future<void> dispose() async {
    _disposed = true;
    _deadline?.cancel();
    _ticker?.cancel();
    _frames.close();
    _subtitles.dispose();
    _snapshot.dispose();
    _qualities.dispose();
  }
}
