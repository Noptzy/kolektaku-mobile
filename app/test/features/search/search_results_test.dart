import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/search/search_bar.dart';
import 'package:kolektaku/features/search/search_tab_header.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'search_support.dart';
import 'search_screen_scene.dart';

void main() {
  testWidgets('opening a result remembers the search and opens its detail', (
    tester,
  ) async {
    final harness = await open(
      tester,
      prepare: (harness) =>
          harness.catalog.searchResult = page([card(7, title: 'Pilihan')]),
    );
    await type(tester, 'pil');
    await tester.tap(find.text('Pilihan'));
    await tester.pumpAndSettle();
    final visit = harness.visits.single;
    expect(visit.path, Routes.detail);
    final request = visit.extra! as DetailRequest;
    expect(request.reference, card(7).reference);
    expect(request.kind, MediaKindDto.anime);
    expect(harness.library.searchHistory, ['pil']);
  });
  testWidgets('the filter sheet hides other formats', (tester) async {
    await open(
      tester,
      prepare: (harness) => harness.catalog.searchResult = page([
        card(1, title: 'Serial', format: 'TV'),
        card(2, title: 'Layar Lebar', format: 'MOVIE'),
      ]),
    );
    await type(tester, 'a');
    expect(find.text('Serial'), findsOneWidget);
    await chooseFilter(tester, ['format-movie']);
    expect(find.text('Serial'), findsNothing);
    expect(find.text('Layar Lebar'), findsOneWidget);
    expect(find.byKey(const Key('active-Film')), findsOneWidget);
    expect(find.byKey(const Key('filter-badge')), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });
  testWidgets('the sheet orders by the best score', (tester) async {
    await open(
      tester,
      prepare: (harness) => harness.catalog.searchResult = page([
        card(1, title: 'Biasa', score: 5),
        card(2, title: 'Terbaik', score: 9.5),
      ]),
    );
    await type(tester, 'a');
    final before = tester.getTopLeft(find.text('Biasa')).dx;
    expect(before, lessThan(tester.getTopLeft(find.text('Terbaik')).dx));
    await chooseFilter(tester, ['order-score']);
    expect(
      tester.getTopLeft(find.text('Terbaik')).dx,
      lessThan(tester.getTopLeft(find.text('Biasa')).dx),
    );
  });
  testWidgets('the bar comes back down when new results start on top', (
    tester,
  ) async {
    await open(
      tester,
      prepare: (harness) =>
          harness.catalog.onSearch = (kind, query, number) async => page([
            for (var one = 0; one < (query == 'a' ? 40 : 1); one++)
              card(one, title: '$query$one'),
          ]),
    );
    final bar = find.byType(SearchBarField);
    final resting = tester.getTopLeft(bar).dy;
    await type(tester, 'a');
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(bar).dy, resting - searchRise);
    await type(tester, 'b');
    expect(tester.getTopLeft(bar).dy, resting);
  });
}
