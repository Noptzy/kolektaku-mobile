import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../playback_engine.dart';
import '../video_quality.dart';
import 'embed_clock.dart';
import 'embed_event.dart';
import 'embed_link.dart';
import 'embed_web_view.dart';

const embedFailure = 'Judul ini belum bisa diputar. Coba lagi sebentar lagi.';
const _tick = Duration(milliseconds: 250);
const _nearTarget = Duration(seconds: 3);

typedef _Shown = ({EmbedPage page, EmbedLink link, GlobalKey key});

class EmbedPlaybackEngine implements PlaybackEngine, LiveQualities {
  EmbedPlaybackEngine({
    required this.pageOf,
    this.surface = embedWebView,
    this.patience = const Duration(seconds: 30),
    DateTime Function()? now,
  }) : _clock = EmbedClock(now: now);

  final EmbedPage? Function(String url) pageOf;
  final EmbedSurface surface;
  final Duration patience;
  final EmbedClock _clock;
  final ValueNotifier<_Shown?> _shown = ValueNotifier(null);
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
  Widget get view => IgnorePointer(
    child: ValueListenableBuilder<_Shown?>(
      valueListenable: _shown,
      builder: (context, shown, _) => shown == null
          ? const SizedBox.shrink()
          : KeyedSubtree(
              key: shown.key,
              child: surface(shown.page, shown.link),
            ),
    ),
  );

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
    final link = _newLink();
    _shown.value = (page: page, link: link, key: GlobalKey());
    _publish();
    unawaited(link.open(start));
  }

  EmbedLink _newLink() {
    late final EmbedLink link;
    bool current() => !_disposed && _shown.value?.link == link;
    return link = EmbedLink(
      onEvent: (event) {
        if (current()) _hear(event);
      },
      onBroken: () {
        if (current()) _fail();
      },
    );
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
      case EmbedSignal.ended:
        _clock
          ..stop()
          ..hear(_length);
        _ticker?.cancel();
      case EmbedSignal.qualities:
        _qualities.value = qualitiesOfHeights(event.heights);
      case EmbedSignal.error:
        return _fail();
    }
    _publish();
  }

  void _begin() {
    _started = true;
    if (_speed != 1) unawaited(_shown.value?.link.speed(_speed));
    _deadline?.cancel();
    _clock.start();
    _ticker?.cancel();
    _ticker = Timer.periodic(_tick, (_) => _publish());
  }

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
  Future<void> play() async => _shown.value?.link.play();

  @override
  Future<void> pause() async => _shown.value?.link.pause();

  @override
  Future<void> seekTo(Duration position) async {
    _target = position;
    _publish();
    await _shown.value?.link.seek(position);
  }

  @override
  Future<void> setSpeed(double speed) async {
    _speed = speed;
    _clock.run(speed);
    _publish();
    if (_started) await _shown.value?.link.speed(speed);
  }

  @override
  Future<List<VideoQuality>> qualities() async => _qualities.value;

  @override
  Future<void> selectQuality(String? id) async =>
      _shown.value?.link.quality(id);

  @override
  Future<void> dispose() async {
    _disposed = true;
    _deadline?.cancel();
    _ticker?.cancel();
    _shown.value = null;
    _snapshot.dispose();
    _qualities.dispose();
  }
}
