import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/destinations.dart';
import 'package:kolektaku/core/theme/glass_tokens.dart';
import 'package:kolektaku/widgets/floating_dock.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../support/screen_shots.dart';
import 'dock_support.dart';
import 'squash_support.dart';
import 'widget_harness.dart';

const _items = [
  BottomDestination(label: 'Satu', icon: LucideIcons.house),
  BottomDestination(label: 'Dua', icon: LucideIcons.search),
  BottomDestination(label: 'Tiga', icon: LucideIcons.bookmark),
  BottomDestination(label: 'Empat', icon: LucideIcons.settings, turn: 0.25),
];

Widget _dock({
  List<BottomDestination> items = _items,
  int index = 0,
  ValueChanged<int>? onSelected,
}) {
  return Align(
    alignment: Alignment.bottomCenter,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: DockMetrics.sideInset),
      child: FloatingDock(
        destinations: items,
        currentIndex: index,
        onSelected: onSelected ?? (_) {},
      ),
    ),
  );
}

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('only the open menu shows its name, all are announced', (
    tester,
  ) async {
    await pumpAtSize(tester, _dock(index: 1));
    expect(find.text('Dua'), findsOneWidget);
    for (final label in ['Satu', 'Tiga', 'Empat']) {
      expect(find.text(label), findsNothing, reason: label);
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
  });

  testWidgets('keeps the design height', (tester) async {
    await pumpAtSize(tester, _dock());
    expect(
      tester.getSize(find.byType(FloatingDock)).height,
      DockMetrics.height,
    );
  });

  testWidgets('tapping a destination reports its index', (tester) async {
    final picked = <int>[];
    await pumpAtSize(tester, _dock(onSelected: picked.add));
    await tester.tap(menu('Tiga'));
    await tester.tap(menu('Satu'));
    expect(picked, [2, 0]);
  });

  for (final size in [phoneLarge, phoneSmall]) {
    testWidgets('five menus stay easy to hit at ${size.width.round()}', (
      tester,
    ) async {
      for (var index = 0; index < appDestinations.length; index++) {
        await pumpAtSize(
          tester,
          _dock(items: appDestinations, index: index),
          size: size,
        );
        await tester.pumpAndSettle();
        final dock = tester.getRect(find.byType(FloatingDock));
        for (final one in appDestinations) {
          final box = tester.getRect(menu(one.label));
          expect(box.height, greaterThanOrEqualTo(48), reason: one.label);
          expect(box.width, greaterThanOrEqualTo(46), reason: one.label);
        }
        final name = tester.getRect(find.text(appDestinations[index].label));
        final slot = tester.getRect(menu(appDestinations[index].label));
        expect(slot.right - name.right, greaterThanOrEqualTo(8));
        expect(slot.right, lessThanOrEqualTo(dock.right));
      }
    });
  }

  testWidgets('a bigger font keeps the name inside its slot', (tester) async {
    await pumpAtSize(
      tester,
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: _dock(items: appDestinations, index: 4),
      ),
      size: phoneSmall,
    );
    await tester.pumpAndSettle();
    final name = tester.getRect(find.text('Pengaturan'));
    final slot = tester.getRect(menu('Pengaturan'));
    expect(slot.right - name.right, greaterThanOrEqualTo(8));
  });

  testWidgets('the open menu is announced as selected', (tester) async {
    await pumpAtSize(tester, _dock(index: 1));
    bool chosen(String label) => tester
        .getSemantics(
          find.descendant(
            of: menu(label),
            matching: find.byType(GestureDetector),
          ),
        )
        .hasFlag(SemanticsFlag.isSelected);
    expect(chosen('Dua'), isTrue);
    expect(chosen('Satu'), isFalse);
  });

  testWidgets('the marker stretches on its way to the new menu', (
    tester,
  ) async {
    await pumpAtSize(tester, _dock());
    final start = squashRect(tester);
    await pumpAtSize(tester, _dock(index: 3));
    await tester.pump(const Duration(milliseconds: 150));
    expect(squashRect(tester).width, greaterThan(start.width));
    await tester.pumpAndSettle();
    expect(squashRect(tester), tester.getRect(menu('Empat')));
  });

  testWidgets('the other icons slide to their new place', (tester) async {
    await pumpAtSize(tester, _dock());
    final before = tester.getCenter(find.byIcon(LucideIcons.search)).dx;
    await pumpAtSize(tester, _dock(index: 3));
    expect(
      tester.getCenter(find.byIcon(LucideIcons.search)).dx,
      closeTo(before, 0.5),
    );
    await tester.pumpAndSettle();
    final slot = tester.getCenter(menu('Dua')).dx;
    expect(
      tester.getCenter(find.byIcon(LucideIcons.search)).dx,
      closeTo(slot, 0.5),
    );
    expect(slot, lessThan(before - 20));
  });

  testWidgets('nothing slides when animations are off', (tester) async {
    Widget still(int index) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _dock(index: index),
    );
    await pumpAtSize(tester, still(0));
    await pumpAtSize(tester, still(3));
    await tester.pump();
    expect(squashRect(tester), tester.getRect(menu('Empat')));
    expect(
      tester.getCenter(find.byIcon(LucideIcons.search)).dx,
      closeTo(tester.getCenter(menu('Dua')).dx, 0.5),
    );
  });
}
