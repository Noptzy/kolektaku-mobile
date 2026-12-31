import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/drag_scroll.dart';

import 'widget_harness.dart';

void main() {
  testWidgets('a mouse drags a row of cards', (tester) async {
    final row = ScrollController();
    addTearDown(row.dispose);
    await pumpAtSize(
      tester,
      ScrollConfiguration(
        behavior: const DragScroll(),
        child: ListView.builder(
          controller: row,
          scrollDirection: Axis.horizontal,
          itemCount: 20,
          itemBuilder: (context, index) => const SizedBox(width: 120),
        ),
      ),
    );
    await tester.drag(
      find.byType(ListView),
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pump();
    expect(row.offset, greaterThan(100));
  });
}
