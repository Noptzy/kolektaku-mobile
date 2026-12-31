import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/season_carousel/slots.dart';

const _sizes = {
  358: (target: 132.0, medium: 0.6, small: 0.3),
  1288: (target: 176.0, medium: 0.6, small: 0.3),
};

void main() {
  final cases = jsonDecode(
    File('test/fixtures/season_slots.json').readAsStringSync(),
  ) as List;

  for (final one in cases.cast<Map<String, dynamic>>()) {
    final width = one['width'] as int;
    final count = one['count'] as int;
    test('matches the design for $count seasons in $width', () {
      final plan = planSlides(width.toDouble(), count, _sizes[width]!);
      final wanted = one['plan'] as Map<String, dynamic>?;
      if (wanted == null) {
        expect(plan, isNull);
        return;
      }
      expect(plan!.large, closeTo(wanted['large'] as num, 0.001));
      expect(plan.thin, closeTo(wanted['thin'] as num, 0.001));
      expect(plan.pitch, closeTo(wanted['pitch'] as num, 0.001));
      expect(plan.turn, wanted['turn']);
      expect(plan.steps, wanted['steps']);
      for (final moment in (one['slots'] as List).cast<Map>()) {
        final at = (moment['at'] as num).toDouble();
        for (final (index, slot) in (moment['slots'] as List).indexed) {
          final mine = slotOf(plan, index, at);
          if (slot == null) {
            expect(mine, isNull, reason: 'slide $index at $at');
            continue;
          }
          final [left, size] = (slot as List).cast<num>();
          expect(mine!.left, closeTo(left, 0.001), reason: '$index at $at');
          expect(mine.size, closeTo(size, 0.001), reason: '$index at $at');
        }
      }
    });
  }
}
