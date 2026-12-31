import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/skip_logic.dart';

import 'seek_bar_scene.dart';

void main() {
  group('skipFractions', () {
    test('turns times into positions on the bar', () {
      final spans = skipFractions([
        skip('intro', 60000, 120000),
        skip('outro', 1080000, 1200000),
      ], length);
      expect(spans[0].$1, closeTo(0.05, 1e-9));
      expect(spans[0].$2, closeTo(0.1, 1e-9));
      expect(spans[1].$1, closeTo(0.9, 1e-9));
      expect(spans[1].$2, closeTo(1, 1e-9));
    });

    test('ignores an unknown length and empty or reversed ranges', () {
      expect(skipFractions([skip('intro', 0, 1000)], Duration.zero), isEmpty);
      expect(
        skipFractions([
          skip('intro', 5000, 5000),
          skip('intro', 9000, 4000),
        ], length),
        isEmpty,
      );
    });

    test('keeps a range that runs past the end inside the bar', () {
      final spans = skipFractions([skip('outro', 1100000, 9999999)], length);
      expect(spans.single.$2, 1);
    });
  });
}
