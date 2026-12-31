import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/row_arrows.dart';
import 'package:kolektaku/widgets/see_all_button.dart';
import 'package:kolektaku/widgets/shelf.dart';

import '../support/screen_shots.dart';
import 'widget_harness.dart';

const _desktop = Size(1440, 900);
const _cardHeight = 200.0;

Key _card(int index) => Key('card-$index');

Widget _shelf({int count = 20, VoidCallback? onAll}) => Align(
  alignment: Alignment.topLeft,
  child: Shelf(
    title: 'Anime sedang ramai',
    height: _cardHeight,
    itemCount: count,
    onAll: onAll,
    itemBuilder: (context, index) => SizedBox(key: _card(index), width: 126),
  ),
);

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('phone: title, gap, and cards sit on the design grid', (
    tester,
  ) async {
    await pumpAtSize(tester, _shelf(onAll: () {}));
    final first = tester.getRect(find.byKey(_card(0)));
    final second = tester.getRect(find.byKey(_card(1)));
    expect(first, const Rect.fromLTWH(16, 52, 126, _cardHeight));
    expect(second.left - first.right, 8);
    expect(tester.getTopLeft(find.text('Anime sedang ramai')).dx, 16);
    final all = tester.getRect(find.byType(SeeAllButton));
    expect(all, const Rect.fromLTWH(328, 2, 46, 36));
    expect(find.text('Lihat semua'), findsNothing);
    expect(find.byType(RowArrows), findsNothing);
  });

  testWidgets('wide: room for the rail, arrows, and a worded button', (
    tester,
  ) async {
    await pumpAtSize(tester, _shelf(onAll: () {}), size: _desktop);
    await tester.pump();
    final first = tester.getRect(find.byKey(_card(0)));
    final second = tester.getRect(find.byKey(_card(1)));
    expect(first.left, 124);
    expect(second.left - first.right, 12);
    expect(find.text('Lihat semua'), findsOneWidget);
    expect(tester.getRect(find.byType(SeeAllButton)).right, 1440 - 28);
    expect(tester.getSize(find.byType(SeeAllButton)).height, 36);
    expect(tester.getSize(find.byType(RowArrows)), const Size(84, 36));
  });

  testWidgets('wide: arrows leave when every card already fits', (
    tester,
  ) async {
    await pumpAtSize(tester, _shelf(count: 3), size: _desktop);
    await tester.pump();
    expect(find.byType(RowArrows), findsNothing);
  });

  testWidgets('wide: arrows move the row and rest at its ends', (tester) async {
    await pumpAtSize(tester, _shelf(), size: _desktop);
    await tester.pump();
    final ahead = find.bySemanticsLabel('Anime sedang ramai: geser ke kanan');
    final back = find.bySemanticsLabel('Anime sedang ramai: geser ke kiri');
    final list = tester.widget<ListView>(find.byType(ListView)).controller!;
    await tester.tap(back, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(list.offset, 0);
    for (var turn = 0; turn < 3; turn++) {
      await tester.tap(ahead);
      await tester.pumpAndSettle();
    }
    expect(list.offset, list.position.maxScrollExtent);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(list.offset, lessThan(list.position.maxScrollExtent));
  });

  testWidgets('see all calls back and names its row', (tester) async {
    var asked = 0;
    await pumpAtSize(tester, _shelf(onAll: () => asked++));
    await tester.tap(find.bySemanticsLabel('Lihat semua Anime sedang ramai'));
    expect(asked, 1);
  });

  testWidgets('survives 130% text', (tester) async {
    await pumpAtSize(
      tester,
      MediaQuery(
        data: const MediaQueryData(
          size: phoneLarge,
          textScaler: TextScaler.linear(1.3),
        ),
        child: _shelf(onAll: () {}),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
