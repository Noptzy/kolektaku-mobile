import 'package:flutter/foundation.dart';

import '../../../src/rust/error.dart';
import 'playback_engine.dart';
import 'retry_plan.dart';

const _steady = Duration(seconds: 10);

class StreamRecovery {
  StreamRecovery({required this.plan, required this.reopen});

  final RetryPlan plan;
  final Future<void> Function() reopen;
  final ValueNotifier<bool> waiting = ValueNotifier(false);
  Duration _from = Duration.zero;
  int _tries = 0;
  bool _watched = false;
  bool _running = false;
  bool _closed = false;
  String? _missed;

  bool get busy => _running;

  void startFrom(Duration position) {
    _from = position;
    _missed = null;
  }

  void forgive() => _tries = 0;

  void observe(PlaybackSnapshot snapshot) {
    if (!snapshot.playing || snapshot.buffering) return;
    if (waiting.value && !_running) waiting.value = false;
    if (snapshot.position - _from < _steady) return;
    _tries = 0;
    _watched = true;
  }

  Future<void> run(
    String reason, {
    required void Function(String problem) onGiveUp,
  }) async {
    if (_running) _missed = reason;
    if (_running || _closed) return;
    _running = true;
    final problem = await _tryAgain(reason);
    _running = false;
    if (_closed) return;
    if (problem != null || !plan.noticeUntilPlaying) waiting.value = false;
    if (problem != null) onGiveUp(problem);
  }

  Future<String?> _tryAgain(String reason) async {
    var problem = reason;
    while (!_closed) {
      final wait = plan.waitBefore(_tries, watched: _watched);
      if (wait == null) return problem;
      _tries++;
      waiting.value = plan.notice != null;
      if (wait > Duration.zero) await Future<void>.delayed(wait);
      if (_closed) return null;
      try {
        _missed = null;
        await reopen();
        final missed = _missed;
        if (missed == null) return null;
        problem = missed;
      } on BridgeError catch (error) {
        problem = error.toString();
        if (error.kind == BridgeErrorKind.notFound) return problem;
      } on Object catch (error) {
        problem = error.toString();
      }
    }
    return null;
  }

  void dispose() {
    _closed = true;
    waiting.dispose();
  }
}
