import 'dart:async';

import 'package:flutter/foundation.dart';

import 'playback_engine.dart';

class StallWatch {
  StallWatch({required this.limit, required this.onStall});

  final Duration? limit;
  final VoidCallback onStall;
  Timer? _timer;
  Duration _at = Duration.zero;

  void observe(PlaybackSnapshot snapshot) {
    final patience = limit;
    if (patience == null || !snapshot.buffering || snapshot.failure != null) {
      return stop();
    }
    if (_timer != null && snapshot.position == _at) return;
    stop();
    _at = snapshot.position;
    _timer = Timer(patience, () {
      _timer = null;
      onStall();
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
