import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';

const _s = Duration(seconds: 1);

void main() {
  test('the loaded part runs from the place of now', () {
    final parts = [(Duration.zero, _s * 30), (_s * 100, _s * 160)];
    expect(loadedUpTo(_s * 10, parts), _s * 30);
    expect(loadedUpTo(_s * 120, parts), _s * 160);
    expect(loadedUpTo(_s * 50, parts), Duration.zero);
    expect(loadedUpTo(_s, const []), Duration.zero);
  });

  test('shares stay inside the video', () {
    final now = PlaybackSnapshot(
      position: _s * 30,
      duration: _s * 60,
      loaded: _s * 90,
    );
    expect(now.fraction, 0.5);
    expect(now.loadedFraction, 1);
    expect(const PlaybackSnapshot().loadedFraction, 0);
  });
}
