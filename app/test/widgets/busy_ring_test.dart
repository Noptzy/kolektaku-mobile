import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/busy_ring.dart';

import 'widget_harness.dart';

const _busy = Key('bar-busy');

Future<void> _show(WidgetTester tester, {required bool busy}) => pumpAtSize(
  tester,
  Center(
    child: BusyRing(
      busy: busy,
      radius: 32,
      child: const SizedBox(width: 300, height: 64),
    ),
  ),
);

BusyRingPainter _painter(WidgetTester tester) =>
    tester
            .widget<CustomPaint>(
              find.descendant(
                of: find.byType(BusyRing),
                matching: find.byType(CustomPaint),
              ),
            )
            .foregroundPainter!
        as BusyRingPainter;

void main() {
  testWidgets('the line runs while busy and rests afterwards', (tester) async {
    await _show(tester, busy: true);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(_busy), findsOneWidget);
    final before = _painter(tester).lap.value;
    await tester.pump(const Duration(milliseconds: 300));
    expect(_painter(tester).lap.value, isNot(before));
    expect(_painter(tester).shown.value, 1);
    await _show(tester, busy: false);
    await tester.pumpAndSettle();
    expect(find.byKey(_busy), findsNothing);
    expect(_painter(tester).shown.value, 0);
  });

  testWidgets('with reduced motion the edge lights up without running', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _show(tester, busy: true);
    await tester.pumpAndSettle();
    expect(_painter(tester).still, isTrue);
    expect(_painter(tester).shown.value, 1);
  });
}
