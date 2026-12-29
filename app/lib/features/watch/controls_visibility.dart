import 'dart:async';

import 'package:flutter/foundation.dart';

import 'player/playback_engine.dart';

class ControlsVisibility extends ChangeNotifier {
  ControlsVisibility({
    required this.isPlaying,
    this.hideAfter = const Duration(seconds: 3),
  });

  final bool Function() isPlaying;
  final Duration hideAfter;
  Timer? _timer;
  bool _visible = true;
  bool _disposed = false;
  ValueListenable<PlaybackSnapshot>? _source;
  bool _wasPlaying = false;

  bool get visible => _visible;

  void follow(ValueListenable<PlaybackSnapshot>? source) {
    _source?.removeListener(_onSnapshot);
    _source = source?..addListener(_onSnapshot);
    _wasPlaying = source?.value.playing ?? false;
    schedule();
  }

  void _onSnapshot() {
    final playing = _source?.value.playing ?? false;
    final began = playing && !_wasPlaying;
    _wasPlaying = playing;
    if (began && _visible) schedule();
  }

  void schedule() {
    _timer?.cancel();
    _timer = Timer(hideAfter, () {
      if (isPlaying()) _set(false);
    });
  }

  void toggle() {
    _set(!_visible);
    if (_visible) schedule();
  }

  void interacted() {
    if (!_visible) _set(true);
    schedule();
  }

  void _set(bool value) {
    if (_disposed || _visible == value) return;
    _visible = value;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    _source?.removeListener(_onSnapshot);
    super.dispose();
  }
}
