import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/error.dart';

import 'search_support.dart';
import 'search_screen_scene.dart';

void main() {
  testWidgets('an empty screen shows past searches and wanted titles', (
    tester,
  ) async {
    await open(
      tester,
      prepare: (harness) {
        harness.library.searchHistory = ['kimi no nawa', 'frieren'];
        harness.catalog.homeResult = HomeDto(
          sections: [
            HomeSectionDto(
              id: 'trending',
              cards: [card(1, title: 'Judul Populer')],
            ),
          ],
          notices: const [],
        );
      },
    );
    expect(find.text('Pencarian terakhir'), findsOneWidget);
    expect(find.text('kimi no nawa'), findsOneWidget);
    expect(find.text('Banyak dicari'), findsOneWidget);
    expect(find.text('Judul Populer'), findsWidgets);
  });
  testWidgets('with nothing to show there is a plain hint', (tester) async {
    await open(tester);
    expect(find.text('Ketik judul untuk mulai mencari.'), findsOneWidget);
  });
  testWidgets('tapping a past search fills the box and searches', (
    tester,
  ) async {
    final harness = await open(
      tester,
      prepare: (harness) {
        harness.library.searchHistory = ['frieren'];
        harness.catalog.searchResult = page([
          card(1, title: 'Sousou no Frieren'),
        ]);
      },
    );
    await tester.tap(find.text('frieren'));
    await tester.pumpAndSettle();
    expect(harness.catalog.searches, ['anime|frieren|1']);
    expect(find.text('Sousou no Frieren'), findsOneWidget);
  });
  testWidgets('clear all empties the past searches', (tester) async {
    final harness = await open(
      tester,
      prepare: (harness) => harness.library.searchHistory = ['frieren'],
    );
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(harness.library.searchHistory, isEmpty);
    expect(find.text('frieren'), findsNothing);
  });
  testWidgets('typing a misspelled title lists the right film', (tester) async {
    final harness = await open(
      tester,
      prepare: (harness) => harness.catalog.searchResult = page([
        card(21519, title: 'Kimi no Na wa.', format: 'MOVIE'),
      ]),
    );
    await type(tester, 'kimi no nawa');
    expect(harness.catalog.searches, ['anime|kimi no nawa|1']);
    expect(find.text('Kimi no Na wa.'), findsOneWidget);
  });
  testWidgets('no results shows a clear message', (tester) async {
    await open(tester);
    await type(tester, 'zzzz');
    expect(find.text('Tidak ketemu'), findsOneWidget);
    expect(find.text('Coba judul lain, atau ejaan aslinya.'), findsOneWidget);
  });
  testWidgets('a network failure shows offline and a retry that works', (
    tester,
  ) async {
    final harness = await open(
      tester,
      prepare: (harness) => harness.catalog.searchError = BridgeError(
        kind: BridgeErrorKind.network,
        detail: 'x',
      ),
    );
    await type(tester, 'a');
    expect(find.text('Tidak ada koneksi'), findsOneWidget);
    harness.catalog.searchError = null;
    harness.catalog.searchResult = page([card(1, title: 'Ketemu')]);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Ketemu'), findsOneWidget);
  });
}
