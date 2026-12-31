import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'player_settings_support.dart';
import 'watch_harness.dart';

void main() {
  testWidgets('the mouse wheel scrolls a long player menu', (tester) async {
    await WatchHarness().open(tester, size: const Size(1440, 560));
    await openServers(tester);
    final menu = find.byKey(playerMenu);
    final list = find.descendant(of: menu, matching: find.byType(Scrollable));
    final position = tester.state<ScrollableState>(list.first).position;
    expect(position.maxScrollExtent, greaterThan(0));
    final mouse = TestPointer(1, PointerDeviceKind.mouse)
      ..hover(tester.getCenter(menu));
    await tester.sendEventToBinding(mouse.scroll(const Offset(0, 40)));
    await tester.pump();
    expect(position.pixels, greaterThan(0));
  });
}
