import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/slide_strip.dart';
import 'package:kolektaku/widgets/squash_group.dart';

import 'widget_harness.dart';

const _look = SquashLook(color: Color(0xFFFFCC00));

Widget _strip(int selected) => Align(
  alignment: Alignment.topLeft,
  child: SlideStrip(
    count: 12,
    selected: selected,
    look: _look,
    itemBuilder: (index) =>
        SizedBox(key: Key('item-$index'), width: 100, height: 40),
  ),
);

Rect _at(WidgetTester tester, int index) =>
    tester.getRect(find.byKey(Key('item-$index')));

void main() {
  testWidgets('the choices stand in one row and the open one is centred', (
    tester,
  ) async {
    await pumpAtSize(tester, _strip(6), size: const Size(390, 300));
    await tester.pumpAndSettle();
    expect(_at(tester, 0).top, _at(tester, 11).top);
    expect(_at(tester, 6).center.dx, closeTo(195, 1));
  });

  testWidgets('a new choice slides to the middle', (tester) async {
    final chosen = ValueNotifier(0);
    addTearDown(chosen.dispose);
    await pumpAtSize(
      tester,
      ValueListenableBuilder<int>(
        valueListenable: chosen,
        builder: (context, value, _) => _strip(value),
      ),
      size: const Size(390, 300),
    );
    await tester.pumpAndSettle();
    expect(_at(tester, 0).left, greaterThanOrEqualTo(0));
    chosen.value = 8;
    await tester.pumpAndSettle();
    expect(_at(tester, 8).center.dx, closeTo(195, 1));
  });

  testWidgets('a strip behind a full page is centred once it shows', (
    tester,
  ) async {
    final cover = OverlayEntry(
      opaque: true,
      builder: (_) => const SizedBox.expand(),
    );
    await pumpAtSize(
      tester,
      Overlay(
        initialEntries: [
          OverlayEntry(maintainState: true, builder: (_) => _strip(6)),
          cover,
        ],
      ),
      size: const Size(390, 300),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    cover.remove();
    await tester.pumpAndSettle();
    expect(_at(tester, 6).center.dx, closeTo(195, 1));
  });
}
