import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../platform/stream_resolver.dart';
import '../../../src/rust/dto/settings.dart';
import '../../../src/rust/dto/stream.dart';
import 'playback_engine.dart';
import 'player_extras.dart';
import 'progress_throttle.dart';
import 'resume_point.dart';
import 'retry_plan.dart';
import 'speed_hold.dart';
import 'stall_watch.dart';
import 'stream_recovery.dart';
import 'video_quality.dart';

export 'retry_plan.dart';
export 'speed_hold.dart' show holdSpeed;

typedef Refetch = Future<ResolvedStream> Function();
typedef ProgressSink = void Function(Duration position, Duration length);

class PlayerSession {
  PlayerSession({
    required this.engine,
    required this._stream,
    required this._refetch,
    this._onProgress,
    this.skipStep = const Duration(seconds: 10),
    this.settings = defaultSettings,
    this.plan = RetryPlan.once,
    this._onGiveUp,
    this._release,
    CueLoader? cueLoader,
  }) {
    extras = PlayerExtras(
      engine: engine,
      settings: settings,
      cueLoader: cueLoaderFor(engine, cueLoader ?? loadCuesFromCore),
      seek: _seek,
    );
  }

  final PlaybackEngine engine;
  final Duration skipStep;
  final SettingsDto settings;
  late final PlayerExtras extras;
  final ValueNotifier<int> quality = ValueNotifier(0);
  final ValueNotifier<String?> failure = ValueNotifier(null);
  final RetryPlan plan;
  final VoidCallback? _onGiveUp;
  final Future<void> Function()? _release;

  ResolvedStream _stream;
  final Refetch _refetch;
  final ProgressSink? _onProgress;
  final ProgressThrottle _throttle = ProgressThrottle();
  final ResumePoint _resume = ResumePoint();
  late final StreamRecovery _recovery = StreamRecovery(
    plan: plan,
    reopen: _reopen,
  );
  late final StallWatch _stall = StallWatch(
    limit: plan.stallLimit,
    onStall: () => _recover('Video berhenti dimuat'),
  );
  bool _closed = false;

  ValueListenable<bool> get waiting => _recovery.waiting;

  List<StreamSourceDto> get sources => _stream.set.sources;

  Future<void> start(Duration startAt) async {
    quality.value = preferredSourceIndex(sources, settings.quality);
    _resume.aim(startAt);
    lightControlOf(engine)?.setLight(settings.pictureLight);
    extras.load(_stream.set, spare: _stream.spare);
    engine.snapshot.addListener(_onSnapshot);
    await _open(startAt);
  }

  Future<void> _open(Duration at) async {
    _recovery.startFrom(at);
    final source = sources[quality.value.clamp(0, sources.length - 1)];
    await engine.open(
      PlayableSource(url: source.url, headers: _stream.headers),
      start: at,
    );
    unawaited(extras.onOpened());
  }

  void _onSnapshot() {
    final snapshot = engine.snapshot.value;
    _stall.observe(snapshot);
    if (snapshot.failure != null) {
      _recover(snapshot.failure!);
      return;
    }
    _recovery.observe(snapshot);
    _resume.observe(snapshot.position);
    unawaited(extras.onLength(snapshot.duration));
    if (snapshot.playing) extras.onPosition(snapshot.position);
    final watched = snapshot.playing && snapshot.position > Duration.zero;
    if (watched && _throttle.shouldReport(snapshot.position)) {
      _onProgress?.call(snapshot.position, snapshot.duration);
    }
  }

  Future<void> _recover(String reason) => _recovery.run(
    reason,
    onGiveUp: (problem) {
      final giveUp = _onGiveUp;
      giveUp == null ? failure.value = problem : giveUp();
    },
  );

  Future<void> _reopen() async {
    final resumeAt = _resume.resolve(engine.snapshot.value.position);
    _stream = await _refetch();
    if (_closed) return;
    extras.load(_stream.set, spare: _stream.spare);
    quality.value = quality.value.clamp(0, sources.length - 1);
    failure.value = null;
    await _open(resumeAt);
  }

  Future<void> retry() async {
    failure.value = null;
    _recovery.forgive();
    await _recover('retry');
  }

  Future<void> comeBack() async {
    if (_recovery.busy) return _recovery.forgive();
    if (failure.value != null || engine.snapshot.value.buffering) await retry();
  }

  Future<void> togglePlay() =>
      engine.snapshot.value.playing ? engine.pause() : engine.play();

  Future<void> seekToFraction(double fraction) {
    final length = engine.snapshot.value.duration;
    return _seek(length * fraction.clamp(0.0, 1.0));
  }

  Future<void> _seek(Duration target) {
    _resume.aim(target);
    _recovery.startFrom(target);
    final snapshot = engine.snapshot.value;
    if (!snapshot.playing && snapshot.duration > Duration.zero) {
      _onProgress?.call(target, snapshot.duration);
    }
    return engine.seekTo(target);
  }

  Future<void> skip(Duration delta) {
    final snapshot = engine.snapshot.value;
    final target = snapshot.position + delta;
    final limit = snapshot.duration;
    final clamped = target < Duration.zero
        ? Duration.zero
        : (limit > Duration.zero && target > limit ? limit : target);
    return _seek(clamped);
  }

  Future<void> setSpeed(double speed) => engine.setSpeed(speed);

  late final SpeedHold _hold = SpeedHold(engine);

  Future<void> holdFast() => _hold.start();

  Future<void> releaseFast() => _hold.end();

  Future<void> selectQuality(int index) async {
    if (index == quality.value || index < 0 || index >= sources.length) return;
    final at = _resume.resolve(engine.snapshot.value.position);
    quality.value = index;
    _resume.aim(at);
    await _open(at);
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    final snapshot = engine.snapshot.value;
    if (snapshot.position > Duration.zero) {
      _onProgress?.call(snapshot.position, snapshot.duration);
    }
    engine.snapshot.removeListener(_onSnapshot);
    _stall.stop();
    await engine.dispose();
    extras.dispose();
    quality.dispose();
    failure.dispose();
    _recovery.dispose();
    await _release?.call();
  }
}
