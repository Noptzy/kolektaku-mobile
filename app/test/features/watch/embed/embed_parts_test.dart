import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/watch/player/embed/embed_clock.dart';
import 'package:kolektaku/features/watch/player/embed/embed_event.dart';
import 'package:kolektaku/features/watch/player/embed/embed_link.dart';

void main() {
  group('embedEventOf', () {
    test('reads the heights of the qualities', () {
      final event = embedEventOf([
        'qualities',
        [480, 1080.0, 'x'],
      ])!;
      expect(event.signal, EmbedSignal.qualities);
      expect(event.heights, [480, 1080]);
      expect(event.at, Duration.zero);
    });

    test('reads the name, the position and the length', () {
      final event = embedEventOf(['time', 12.5, 100])!;
      expect(event.signal, EmbedSignal.time);
      expect(event.at, const Duration(milliseconds: 12500));
      expect(event.length, const Duration(seconds: 100));
    });

    test('ignores unknown names and broken numbers', () {
      expect(embedEventOf([]), isNull);
      expect(embedEventOf(['episode', 1, 2]), isNull);
      final event = embedEventOf(['play', double.nan, 'x'])!;
      expect(event.at, Duration.zero);
      expect(event.length, Duration.zero);
    });
  });

  group('EmbedClock', () {
    late DateTime now;
    late EmbedClock clock;

    void pass(int millis) => now = now.add(Duration(milliseconds: millis));

    setUp(() {
      now = DateTime(2026);
      clock = EmbedClock(now: () => now);
    });

    test('moves on between two reports but never far ahead', () {
      clock
        ..hear(const Duration(seconds: 10))
        ..start();
      pass(500);
      expect(clock.position, const Duration(milliseconds: 10500));
      pass(9000);
      expect(clock.position, const Duration(milliseconds: 11500));
    });

    test('runs as fast as the film does', () {
      clock.start();
      pass(500);
      clock.run(2);
      pass(500);
      expect(clock.position, const Duration(milliseconds: 1500));
    });

    test('is stalled when the reports stop while it runs', () {
      clock.start();
      pass(2000);
      expect(clock.stalled, isFalse);
      pass(1000);
      expect(clock.stalled, isTrue);
      clock.hear(const Duration(seconds: 1));
      expect(clock.stalled, isFalse);
    });

    test('stands still after a stop', () {
      clock.start();
      pass(400);
      clock.stop();
      pass(5000);
      expect(clock.position, const Duration(milliseconds: 400));
      expect(clock.stalled, isFalse);
    });
  });

  test('commands wait until the page is there', () async {
    final link = EmbedLink(onEvent: (_) {}, onBroken: () {});
    final scripts = <String>[];
    final opening = link.open(const Duration(seconds: 90));
    final seeking = link.seek(const Duration(milliseconds: 1500));
    await Future<void>.delayed(Duration.zero);
    expect(scripts, isEmpty);
    link.attach((script) async => scripts.add(script));
    await Future.wait([opening, seeking]);
    await link.play();
    await link.pause();
    expect(scripts, [
      'window.embed.open(90)',
      'window.embed.seek(1.5)',
      'window.embed.play()',
      'window.embed.pause()',
    ]);
  });
}
