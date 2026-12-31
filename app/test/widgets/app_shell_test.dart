import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/search/search_tab_screen.dart';
import 'package:kolektaku/widgets/floating_dock.dart';
import 'package:kolektaku/widgets/option_chip.dart';

import 'app_shell_scene.dart';

void main() {
  testWidgets('starts on the home page with five destinations in order', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Kolektaku'), findsNothing);
    expect(bar('Beranda'), findsOneWidget);
    expect(bar('Cari'), findsOneWidget);
    expect(bar('Koleksi'), findsOneWidget);
    expect(bar('Pengaturan'), findsOneWidget);
    expect(
      tester
          .widget<FloatingDock>(find.byType(FloatingDock))
          .destinations
          .map((one) => one.label),
      ['Beranda', 'Jadwal', 'Cari', 'Koleksi', 'Pengaturan'],
    );
  });

  testWidgets('the root path lands on the home page', (tester) async {
    await open(tester, at: '/');
    expect(currentTab(tester), 0);
  });

  testWidgets('tapping each destination switches the screen', (tester) async {
    await open(tester, at: '/koleksiku');
    expect(currentTab(tester), 3);
    for (final (index, label) in [
      (1, 'Jadwal'),
      (2, 'Cari'),
      (3, 'Koleksi'),
      (4, 'Pengaturan'),
      (0, 'Beranda'),
    ]) {
      await tester.tap(bar(label));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(currentTab(tester), index, reason: label);
    }
  });

  testWidgets('search is its own tab, without scope buttons', (tester) async {
    await open(tester);
    expect(find.text(searchPlaceholder), findsNothing);
    await tester.tap(bar('Cari'));
    await tester.pumpAndSettle();
    expect(find.text(searchPlaceholder), findsOneWidget);
    for (final scope in ['Komik', 'Karakter', 'Staf', 'Studio']) {
      expect(find.widgetWithText(OptionChip, scope), findsNothing);
    }
  });

  testWidgets('the settings tab shows the settings screen', (tester) async {
    await open(tester);
    await tester.tap(bar('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan'), findsWidgets);
    expect(find.byKey(const Key('settings-row-menonton')), findsOneWidget);
    expect(find.text('Subtitle Indonesia'), findsOneWidget);
  });

  testWidgets('system back from another tab returns to the home page first', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(bar('Koleksi'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(currentTab(tester), 0);
  });

  testWidgets('every destination is at least 48 dp and announced', (
    tester,
  ) async {
    await open(tester);
    for (final label in [
      'Beranda',
      'Jadwal',
      'Cari',
      'Koleksi',
      'Pengaturan',
    ]) {
      final size = tester.getSize(
        find.descendant(of: bar(label), matching: find.byType(GestureDetector)),
      );
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
      expect(size.width, greaterThanOrEqualTo(48), reason: label);
    }
    final selected = tester.getSemantics(
      find.descendant(
        of: bar('Beranda'),
        matching: find.byType(GestureDetector),
      ),
    );
    expect(selected.hasFlag(SemanticsFlag.isSelected), isTrue);
    expect(selected.hasFlag(SemanticsFlag.isButton), isTrue);
  });
}
