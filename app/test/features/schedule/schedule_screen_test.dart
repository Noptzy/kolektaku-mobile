import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/timeline/time_card.dart';

import '../../support/screen_shots.dart';
import 'schedule_screen_scene.dart';

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('days carry their names, dates, and first six titles', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('12 akan tayang', findRichText: true), findsOneWidget);
    expect(find.text('Hari ini'), findsOneWidget);
    expect(find.text('30 Desember'), findsOneWidget);
    expect(find.text('22.00'), findsNWidgets(6));
  });

  testWidgets('a long day opens whole and folds again', (tester) async {
    await open(tester);
    await tester.tap(find.text('Semua (10)'));
    await tester.pumpAndSettle();
    expect(find.text('Anime 30'), findsOneWidget);
    await tester.tap(find.text('Ringkas'));
    await tester.pumpAndSettle();
    expect(find.text('Anime 30'), findsNothing);
  });

  testWidgets('a wide screen holds eight titles in four columns', (
    tester,
  ) async {
    await open(tester, size: const Size(1440, 900));
    final cards = find.byType(TimeCard);
    expect(tester.getTopLeft(cards.at(0)).dx, 300);
    expect(tester.getSize(cards.at(0)).width, 264.5);
    expect(
      tester.getTopLeft(cards.at(3)).dy,
      tester.getTopLeft(cards.at(0)).dy,
    );
    expect(find.text('Semua (10)'), findsOneWidget);
  });

  testWidgets('the name of the day stays on screen while its titles pass', (
    tester,
  ) async {
    await open(tester);
    final before = tester.getTopLeft(find.text('Hari ini')).dy;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    final now = tester.getTopLeft(find.text('Hari ini')).dy;
    expect(before, greaterThan(150));
    expect(now, inInclusiveRange(0, 20));
  });

  testWidgets('each kind can be picked on its own', (tester) async {
    await open(tester);
    await tester.tap(find.text('Series').first);
    await tester.pumpAndSettle();
    expect(find.text('Series 3'), findsOneWidget);
    expect(find.text('Get Yancy'), findsOneWidget);
    expect(find.byType(TimeCard), findsOneWidget);
  });

  testWidgets('earlier shows yesterday', (tester) async {
    await open(tester);
    await tapToggle(tester, 'past');
    expect(find.text('Kemarin Malam'), findsOneWidget);
    expect(find.text('Sudah tayang'), findsOneWidget);
    expect(find.text('1 sudah tayang', findRichText: true), findsOneWidget);
  });
}
