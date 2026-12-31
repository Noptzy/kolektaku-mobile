import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/focus_door.dart';
import 'package:kolektaku/widgets/pressable.dart';
import 'package:kolektaku/widgets/touch_feel.dart';

import 'widget_harness.dart';

bool ringed(WidgetTester tester, Finder door) => tester
    .widgetList<CustomPaint>(
      find.descendant(of: door, matching: find.byType(CustomPaint)),
    )
    .any((paint) => paint.foregroundPainter is FocusRing);

void main() {
  testWidgets('tab shows a ring and enter opens', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    var opened = 0;
    await pumpAtSize(
      tester,
      Center(
        child: Pressable(
          onTap: () => opened++,
          child: const SizedBox(width: 60, height: 40),
        ),
      ),
    );
    final door = find.byType(FocusDoor);
    expect(ringed(tester, door), isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ringed(tester, door), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(opened, 1);
  });

  testWidgets('a door without an action is skipped', (tester) async {
    await pumpAtSize(
      tester,
      const Pressable(onTap: null, child: SizedBox(width: 60, height: 40)),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(ringed(tester, find.byType(FocusDoor)), isFalse);
  });

  testWidgets('the mouse lights a touch feel', (tester) async {
    var lit = false;
    await pumpAtSize(
      tester,
      Center(
        child: TouchFeel(
          onTap: () {},
          builder: (context, {required pressed, required hovered}) {
            lit = hovered;
            return const SizedBox(width: 60, height: 40);
          },
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(1, 1));
    await mouse.moveTo(tester.getCenter(find.byType(TouchFeel)));
    await tester.pump();
    expect(lit, isTrue);
  });
}
