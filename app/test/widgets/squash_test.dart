import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/scope_chips.dart';
import 'package:kolektaku/widgets/segment_switch.dart';
import 'package:kolektaku/widgets/squash_motion.dart';

import 'squash_support.dart';
import 'widget_harness.dart';

const _from = Rect.fromLTWH(0, 0, 100, 40);
const _to = Rect.fromLTWH(300, 0, 100, 40);

Widget _switch(int selected) => Align(
  alignment: Alignment.topCenter,
  child: SegmentSwitch<int>(
    options: [
      for (var index = 0; index < 4; index++)
        (key: Key('part-$index'), value: index, label: 'Bagian $index'),
    ],
    selected: selected,
    onChanged: (_) {},
  ),
);

Widget _chips(int selected) => Align(
  alignment: Alignment.topLeft,
  child: ScopeChips<int>(
    options: [
      for (final (index, label) in ['Semua', 'Film & series'].indexed)
        (key: Key('chip-$index'), value: index, label: label),
    ],
    selected: selected,
    onChanged: (_) {},
  ),
);

void main() {
  test('on the way the shape grows longer and flatter', () {
    final middle = squashedRect(_from, _to, 0.35);
    expect(middle.width, greaterThan(_from.width * 1.5));
    expect(middle.height, lessThan(_from.height));
    expect(middle.center.dy, _from.center.dy);
  });

  test('the shape starts and lands exactly on its places', () {
    expect(squashedRect(_from, _to, 0), _from);
    expect(squashedRect(_from, _to, 1), _to);
    expect(squashedRect(_to, _from, 1), _from);
  });

  test('it never collapses, whichever way it goes', () {
    for (final (from, to) in [(_from, _to), (_to, _from)]) {
      for (var step = 0; step <= 50; step++) {
        final rect = squashedRect(from, to, step / 50);
        expect(rect.width, greaterThanOrEqualTo(85.9));
        expect(rect.height, inInclusiveRange(27, 43));
      }
    }
  });

  test('a choice on another line moves there without flattening', () {
    final below = _to.translate(-300, 60);
    final middle = squashedRect(_from, below, 0.35);
    expect(middle.height, greaterThan(_from.height));
    expect(squashedRect(_from, below, 1), below);
  });

  testWidgets('the selected part is filled like a button', (tester) async {
    await pumpAtSize(tester, _switch(1));
    final pill = squashRect(tester);
    final part = tester.getRect(find.byKey(const Key('part-1')));
    expect(pill.center.dx, closeTo(part.center.dx, 0.5));
    expect(pill.height, part.height - 8);
    expect(pill.width, part.width - 8);
  });

  testWidgets('a new choice stretches over and settles', (tester) async {
    await pumpAtSize(tester, _switch(0));
    final start = squashRect(tester);
    await pumpAtSize(tester, _switch(3));
    await tester.pump(const Duration(milliseconds: 150));
    final moving = squashRect(tester);
    expect(moving.width, greaterThan(start.width * 1.3));
    await tester.pumpAndSettle();
    final part = tester.getRect(find.byKey(const Key('part-3')));
    expect(squashRect(tester).center.dx, closeTo(part.center.dx, 0.5));
  });

  testWidgets('changing course goes on from where the shape is', (
    tester,
  ) async {
    await pumpAtSize(tester, _switch(0));
    await pumpAtSize(tester, _switch(3));
    await tester.pump(const Duration(milliseconds: 150));
    final before = squashRect(tester);
    await pumpAtSize(tester, _switch(1));
    expect(squashRect(tester).center.dx, closeTo(before.center.dx, 1));
    await tester.pumpAndSettle();
    final part = tester.getRect(find.byKey(const Key('part-1')));
    expect(squashRect(tester).center.dx, closeTo(part.center.dx, 0.5));
  });

  testWidgets('chips of different widths are matched', (tester) async {
    await pumpAtSize(tester, _chips(0));
    final narrow = squashRect(tester).width;
    await pumpAtSize(tester, _chips(1));
    await tester.pumpAndSettle();
    expect(squashRect(tester).width, greaterThan(narrow));
  });
}
