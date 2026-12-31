import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../playback_engine.dart';
import '../video_quality.dart';
import 'embed_clock.dart';
import 'embed_deadline.dart';
import 'embed_event.dart';
import 'embed_frames.dart';
import 'embed_light.dart';
import 'embed_link.dart';
import 'embed_qualities.dart';
import 'embed_remote.dart';
import 'embed_subtitles.dart';
import 'embed_voices.dart';
import 'embed_web_view.dart';

export 'embed_deadline.dart' show embedFailure;

const _tick = Duration(milliseconds: 250);
const _nearTarget = Duration(seconds: 3);

class EmbedPlaybackEngine
    with EmbedRemote, EmbedQualities, EmbedLight, EmbedVoices, EmbedTold
    implements PlaybackEngine {
  EmbedPlaybackEngine({
    required this.pageOf,
    this.versionsOf,
    EmbedSurface surface = embedWebView,
    this.patience = const Duration(seconds: 25),
    SpokenLanguage? spoken,
    DateTime Function()? now,
  }) : _clock = EmbedClock(now: now),
       spoken = spoken ?? SpokenLanguage() {
    _frames = EmbedFrames(surface: surface, onEvent: _hear, onBroken: _fail);
  }

  final EmbedPage? Function(String url) pageOf;
  final AskVersions? Function(String url)? versionsOf;
  final Duration patience;
  @override
  final SpokenLanguage spoken;
  final EmbedClock _clock;
  late final EmbedFrames _frames;
  late final EmbedSubtitles _subtitles = EmbedSubtitles(
    ask: (label) => unawaited(_frames.link?.subtitle(label)),
    match: (url, versions, by) =>
        unawaited(_frames.link?.follow(url, versions, by)),
  );
  final ValueNotifier<PlaybackSnapshot> _snapshot = ValueNotifier(
    const PlaybackSnapshot(),
  );
  Duration _length = Duration.zero;
  Duration? _target;
  double _speed = 1;
  bool _started = false;
  bool _disposed = false;
  Timer? _ticker;
  final EmbedDeadline _deadline = EmbedDeadline();

  @override
  EmbedLink? get pageLink => _frames.link;

  @override
  ValueListenable<PlaybackSnapshot> get snapshot => _snapshot;

  @override
  EmbedSubtitles get told => _subtitles;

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
    heardQualities.value = const [];
    heardVoices.value = const [];
    hearDeep(deep: false);
    _clock.rest(start);
    _deadline.give(patience, _fail);
    _subtitles.reset(versionsOf?.call(source.url));
    final link = _frames.show(page);
    _publish();
    unawaited(link.open(start));
  }

  void _hear(EmbedEvent event) {
    if (event.length > Duration.zero) _length = event.length;
    switch (event.signal) {
      case EmbedSignal.ready:
        if (!_started) _deadline.give(readyPatience, _fail);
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
        final target = _target ?? event.at;
        if ((event.at - target).abs() > _nearTarget) return;
        _target = null;
        _clock.hear(event.at);
        final moving = _frames.link?.motion.advances(event.at) ?? false;
        if (moving && !_clock.running) _begin();
      case EmbedSignal.ended:
        _clock.rest(_length);
        _ticker?.cancel();
      case EmbedSignal.qualities:
        heardQualities.value = qualitiesOfHeights(event.heights);
      case EmbedSignal.tracks || EmbedSignal.lines || EmbedSignal.shift:
        return hearTold(event);
      case EmbedSignal.voices:
        return unawaited(hearVoices(event.voices));
      case EmbedSignal.deep:
        return hearDeep(deep: true);
      case EmbedSignal.error:
        return _fail();
    }
    _publish();
  }

  void _begin() {
    if (!_started) remindLight();
    _started = true;
    if (_speed != 1) unawaited(_frames.link?.speed(_speed));
    _deadline.lift();
    _clock.start();
    _ticker?.cancel();
    _ticker = Timer.periodic(_tick, (_) {
      _clock.silentFor(patience) ? _fail() : _publish();
    });
  }

  void _land() {
    _clock.hear(_target ?? _clock.position);
    _target = null;
    _publish();
  }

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
    _deadline.lift();
    _ticker?.cancel();
    _clock.stop();
    _snapshot.value = PlaybackSnapshot(
      position: _clock.position,
      duration: _length,
      failure: embedFailure,
    );
  }

  @override
  Future<void> seekTo(Duration position) async {
    _target = position;
    if (_started && !_clock.running) _deadline.give(readyPatience, _land);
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
  Future<void> dispose() async {
    _disposed = true;
    _deadline.lift();
    _ticker?.cancel();
    _frames.close();
    _subtitles.dispose();
    _snapshot.dispose();
    heardQualities.dispose();
    heardVoices.dispose();
    heardDeep.dispose();
  }
}
