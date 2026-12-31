import 'playback_engine.dart';

const holdSpeed = 2.0;

class SpeedHold {
  SpeedHold(this.engine);

  final PlaybackEngine engine;
  double? _before;

  Future<void> start() {
    _before ??= engine.snapshot.value.speed;
    return engine.setSpeed(holdSpeed);
  }

  Future<void> end() {
    final before = _before;
    _before = null;
    return before == null ? Future.value() : engine.setSpeed(before);
  }
}
