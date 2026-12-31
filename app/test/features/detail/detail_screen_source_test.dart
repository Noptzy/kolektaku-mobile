import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  group('source', () {
    testWidgets('never names the site behind the list', (tester) async {
      await open(tester);
      expect(find.textContaining('Kuramanime'), findsNothing);
      expect(find.textContaining('Sumber:'), findsNothing);
      await openMenu(tester);
      expect(find.text('Ganti sumber'), findsNothing);
    });

    testWidgets('with several sources a neutral switch appears', (
      tester,
    ) async {
      await open(
        tester,
        prepare: (harness) => harness.catalog.detailResult = catalogView(
          sources: [
            link('kura', name: 'Kuramanime'),
            link('lain', name: 'Sumber Lain', units: 12),
          ],
        ),
      );
      await openMenu(tester);
      expect(find.text('Ganti sumber'), findsOneWidget);
      expect(find.textContaining('Kuramanime'), findsNothing);
    });

    testWidgets('choosing another source reloads the list from it', (
      tester,
    ) async {
      final opened = await open(
        tester,
        prepare: (harness) => harness.catalog.detailResult = catalogView(
          sources: [
            link('kura', name: 'Kuramanime'),
            link('lain', name: 'Sumber Lain', units: 12),
          ],
        ),
      );
      await pickFromMenu(tester, 'Ganti sumber');
      expect(find.text('Pilih sumber'), findsOneWidget);
      expect(find.text('Sumber 1'), findsOneWidget);
      expect(find.textContaining('Kuramanime'), findsNothing);
      await tester.tap(find.text('Sumber 2'));
      await tester.pumpAndSettle();
      expect(opened.harness.catalog.unitSources.last, 'lain');
    });

    testWidgets('"Bukan ini?" lets the user pick the right title', (
      tester,
    ) async {
      final opened = await open(
        tester,
        prepare: (harness) {
          harness.sources.statuses = const [
            SourceStatusDto(
              id: 'kura',
              name: 'Kuramanime',
              kind: MediaKindDto.anime,
              enabled: true,
              skipped: false,
              summary: '',
            ),
          ];
          harness.catalog.candidateResult = const [
            SourceItemDto(source: 'kura', item: 'benar', title: 'Judul Benar'),
          ];
        },
      );
      await pickFromMenu(tester, 'Bukan ini?');
      await tester.tap(find.text('Judul Benar'));
      await tester.pumpAndSettle();
      expect(opened.harness.catalog.selected, ['kura|benar']);
      expect(opened.harness.catalog.detailCalls, 2);
    });

    testWidgets('a manual choice can be forgotten', (tester) async {
      final opened = await open(
        tester,
        prepare: (harness) {
          harness.catalog.detailResult = catalogView(
            sources: [link('kura', name: 'Kuramanime', manual: true)],
          );
          harness.sources.statuses = const [
            SourceStatusDto(
              id: 'kura',
              name: 'Kuramanime',
              kind: MediaKindDto.anime,
              enabled: true,
              skipped: false,
              summary: '',
            ),
          ];
        },
      );
      await pickFromMenu(tester, 'Bukan ini?');
      await tester.tap(find.text('Lupakan pilihan saya'));
      await tester.pumpAndSettle();
      expect(opened.harness.catalog.forgotten, [filmId.toString()]);
    });
  });
  group('limited data', () {
    testWidgets('a site-only title says so and still lists episodes', (
      tester,
    ) async {
      await open(tester, view: siteView());
      expect(find.text('Judul Situs'), findsOneWidget);
      expect(find.text('Data terbatas'), findsOneWidget);
      expect(find.text('Sinopsis belum tersedia.'), findsOneWidget);
      expect(find.text('Tonton'), findsOneWidget);
      await scrollTo(tester, find.text('12 episode'));
      expect(find.text('12 episode'), findsOneWidget);
    });

    testWidgets('its info panel shows what the site knows', (tester) async {
      await open(tester, view: siteView());
      await scrollTo(tester, find.text('Terbaru'));
      expect(find.text('Tipe'), findsOneWidget);
      expect(find.text('Terbaru'), findsOneWidget);
    });
  });
}
