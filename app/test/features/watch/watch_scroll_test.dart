import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/episode_row.dart';
import 'package:kolektaku/features/watch/watch_scroll.dart';

void main() {
  group('scrollTargetFor', () {
    test('a row already on screen needs no scrolling', () {
      expect(
        scrollTargetFor(
          top: 300 + 0 * episodeRowHeight,
          height: episodeRowHeight,
          offset: 0,
          viewport: 547,
          maxExtent: 5000,
        ),
        isNull,
      );
    });

    test('a row far down is brought a quarter of the way from the top', () {
      final target = scrollTargetFor(
        top: 300 + 100 * episodeRowHeight,
        height: episodeRowHeight,
        offset: 0,
        viewport: 600,
        maxExtent: 20000,
      );
      expect(target, 300 + 100 * episodeRowHeight - 150);
    });

    test('a row above the viewport is brought back into view', () {
      final target = scrollTargetFor(
        top: 300 + 2 * episodeRowHeight,
        height: episodeRowHeight,
        offset: 2000,
        viewport: 600,
        maxExtent: 20000,
      );
      expect(target, isNotNull);
      expect(target! < 2000, isTrue);
    });

    test('the target never leaves the scrollable range', () {
      expect(
        scrollTargetFor(
          top: 300 + 1000 * episodeRowHeight,
          height: episodeRowHeight,
          offset: 0,
          viewport: 600,
          maxExtent: 800,
        ),
        800,
      );
      expect(
        scrollTargetFor(
          top: 0 + 5 * episodeRowHeight,
          height: episodeRowHeight,
          offset: 9000,
          viewport: 600,
          maxExtent: -1,
        ),
        0,
      );
    });

    test('a row partly hidden at the bottom is scrolled into view', () {
      final target = scrollTargetFor(
        top: 300 + 3 * episodeRowHeight,
        height: episodeRowHeight,
        offset: 0,
        viewport: 600,
        maxExtent: 20000,
      );
      expect(target, isNotNull);
    });
  });
}
