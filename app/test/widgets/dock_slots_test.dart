import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/dock_slots.dart';

void main() {
  test('the active slot fits its words and the rest share what is left', () {
    final slots = dockSlots(room: 346, count: 5, label: 60);
    expect(slots.active, 24 + 8 + 60 + 36);
    expect(slots.rest * 4 + slots.active, closeTo(346, 0.001));
    expect(slots.lead, closeTo(16, 0.001));
  });

  test('a narrow phone trims the side room before the touch size', () {
    final slots = dockSlots(room: 316, count: 5, label: 72);
    expect(slots.active, 316 - 4 * 48);
    expect(slots.rest, 48);
  });

  test('the words are never cut even when nothing is left to trim', () {
    final slots = dockSlots(room: 300, count: 5, label: 110);
    expect(slots.active, 24 + 8 + 110 + 20);
    expect(slots.rest * 4 + slots.active, closeTo(300, 0.001));
  });

  test('icon centers follow the slots on both sides of the active one', () {
    final slots = dockSlots(room: 346, count: 5, label: 60);
    expect(dockIconCenter(slots, 0, 2), closeTo(slots.rest / 2, 0.001));
    expect(
      dockIconCenter(slots, 2, 2),
      closeTo(2 * slots.rest + slots.lead + 12, 0.001),
    );
    expect(dockIconCenter(slots, 4, 2), closeTo(346 - slots.rest / 2, 0.001));
  });

  test('a single menu takes only what it needs', () {
    expect(dockSlots(room: 346, count: 1, label: 60).rest, 0);
  });
}
