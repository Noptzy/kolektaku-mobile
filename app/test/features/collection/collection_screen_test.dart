import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/src/rust/dto/downloads.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../detail/detail_support.dart' show ref;
import '../downloads/download_support.dart' show job;
import 'collection_support.dart';

void main() {
  testWidgets('an empty collection says so and leads to the search', (
    tester,
  ) async {
    final harness = await open(tester);
    expect(find.text('Koleksi'), findsOneWidget);
    expect(find.text('Masih kosong'), findsOneWidget);
    expect(find.text('Riwayat'), findsNothing);
    expect(find.text('Disimpan'), findsNothing);
    await tester.tap(find.text('Cari judul'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.search);
  });

  testWidgets('history and saved titles stand in their own rows', (
    tester,
  ) async {
    await open(
      tester,
      history: [progress(1, title: 'Riwayat Satu')],
      favorites: [favorite(3, title: 'Simpanan Tiga')],
    );
    expect(find.text('Riwayat'), findsOneWidget);
    expect(find.text('Riwayat Satu'), findsOneWidget);
    expect(find.text('Episode 2 · sisa 10 mnt'), findsOneWidget);
    expect(find.text('Disimpan'), findsOneWidget);
    expect(find.text('Simpanan Tiga'), findsOneWidget);
  });

  testWidgets('a title seen for many episodes is one card in the row', (
    tester,
  ) async {
    await open(
      tester,
      history: [
        for (var unit = 5.0; unit > 0; unit--)
          progress(1, unit: unit, title: 'Satu Judul'),
      ],
    );
    expect(find.text('Satu Judul'), findsOneWidget);
    await openWhole(tester);
    expect(find.text('Satu Judul'), findsNWidgets(5));
  });

  testWidgets('downloaded titles have their own row', (tester) async {
    final harness = await open(
      tester,
      prepare: (harness) => harness.downloads.jobs = [
        job(1, DownloadPhaseDto.done, filePath: 'satu.mkv'),
      ],
    );
    expect(find.text('Unduhan'), findsOneWidget);
    expect(find.text('1 episode tersimpan'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Lihat semua Unduhan'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.downloads);
  });

  testWidgets('everything is shown until a kind is chosen', (tester) async {
    await open(
      tester,
      history: [
        progress(1, title: 'Tontonan'),
        progress(2, kind: MediaKindDto.manga, title: 'Bacaan'),
      ],
      favorites: [favorite(3, kind: MediaKindDto.manga, title: 'Komik Fav')],
    );
    expect(find.text('Tontonan'), findsOneWidget);
    expect(find.text('Bacaan'), findsOneWidget);
    await pickKind(tester, 'manga');
    expect(find.text('Bacaan'), findsOneWidget);
    expect(find.text('Komik Fav'), findsOneWidget);
    expect(find.text('Tontonan'), findsNothing);
  });

  testWidgets('novels have their own part of the collection', (tester) async {
    final harness = await open(
      tester,
      history: [
        progress(1, title: 'Tontonan'),
        progress(2, kind: MediaKindDto.novel, title: 'Bacaan Novel'),
      ],
      favorites: [favorite(3, kind: MediaKindDto.novel, title: 'Novel Fav')],
    );
    await pickKind(tester, 'novel');
    expect(find.text('Bacaan Novel'), findsOneWidget);
    expect(find.text('Novel Fav'), findsOneWidget);
    expect(find.text('Tontonan'), findsNothing);
    await tester.tap(find.text('Novel Fav'));
    await tester.pumpAndSettle();
    final request = harness.visits.single.extra! as DetailRequest;
    expect(request.kind, MediaKindDto.novel);
  });

  testWidgets('a favorite opens its detail too', (tester) async {
    final harness = await open(tester, favorites: [favorite(6, title: 'Fav')]);
    await tester.tap(find.text('Fav'));
    await tester.pumpAndSettle();
    expect((harness.visits.single.extra! as DetailRequest).reference, ref(6));
  });
}
