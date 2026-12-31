import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/destinations.dart';
import 'package:kolektaku/widgets/rail_name.dart';
import 'package:kolektaku/widgets/side_rail.dart';

import 'dock_support.dart';
import 'widget_harness.dart';

const _desktop = Size(1440, 900);

Widget _rail({ValueChanged<int>? onSelected}) => Stack(
  children: [
    RailPlace(
      child: SideRail(
        destinations: appDestinations,
        currentIndex: 0,
        onSelected: onSelected ?? (_) {},
      ),
    ),
  ],
);

bool _named(WidgetTester tester, String label) => tester
    .widgetList<RailName>(find.byType(RailName))
    .singleWhere((one) => one.label == label)
    .shown;

void main() {
  testWidgets('the plate is slim and every menu stays easy to hit', (
    tester,
  ) async {
    await pumpAtSize(tester, _rail(), size: _desktop);
    expect(tester.getSize(find.byType(SideRail)), const Size(64, 288));
    for (final one in appDestinations) {
      expect(tester.getSize(menu(one.label)), const Size(52, 52));
      expect(find.bySemanticsLabel(one.label), findsOneWidget);
    }
  });

  testWidgets('pointing at a menu names it on the right', (tester) async {
    await pumpAtSize(tester, _rail(), size: _desktop);
    expect(_named(tester, 'Koleksi'), isFalse);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(menu('Koleksi')));
    await tester.pumpAndSettle();
    expect(_named(tester, 'Koleksi'), isTrue);
    expect(
      tester.getTopLeft(find.text('Koleksi')).dx,
      greaterThan(tester.getTopRight(find.byType(SideRail)).dx),
    );
    await mouse.moveTo(tester.getCenter(menu('Jadwal')));
    await tester.pumpAndSettle();
    expect(_named(tester, 'Koleksi'), isFalse);
    expect(_named(tester, 'Jadwal'), isTrue);
  });

  testWidgets('the keyboard reaches a menu and opens it', (tester) async {
    final picked = <int>[];
    await pumpAtSize(tester, _rail(onSelected: picked.add), size: _desktop);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(_named(tester, 'Jadwal'), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(picked, [1]);
  });
}
