import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/destinations.dart';
import 'package:kolektaku/widgets/dock_icon.dart';
import 'package:kolektaku/widgets/dock_item.dart';

import 'widget_harness.dart';

Future<void> _show(
  WidgetTester tester,
  BottomDestination destination, {
  required bool selected,
}) => pumpAtSize(
  tester,
  Center(
    child: DockIcon(
      destination: destination,
      selected: selected,
      pressed: false,
      hovered: false,
    ),
  ),
);

Matrix4 _pose(WidgetTester tester) =>
    tester.renderObject<RenderBox>(find.byType(Icon).last).getTransformTo(null);

void main() {
  for (final destination in appDestinations) {
    testWidgets('the ${destination.label} icon moves when it is chosen', (
      tester,
    ) async {
      await _show(tester, destination, selected: false);
      final resting = _pose(tester);
      await _show(tester, destination, selected: true);
      await tester.pump(const Duration(milliseconds: 90));
      expect(_pose(tester), isNot(resting));
      await tester.pumpAndSettle();
      if (destination.turn == 0) expect(_pose(tester), resting);
    });
  }

  testWidgets('with reduced motion the icon stays in place', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final home = appDestinations.first;
    await _show(tester, home, selected: false);
    final resting = _pose(tester);
    await _show(tester, home, selected: true);
    await tester.pump(const Duration(milliseconds: 90));
    expect(_pose(tester), resting);
  });
}
