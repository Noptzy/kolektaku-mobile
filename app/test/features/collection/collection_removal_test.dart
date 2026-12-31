import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../detail/detail_support.dart' show ref;
import 'collection_support.dart';

void main() {
  testWidgets('removing a history row hides it and offers an undo', (
    tester,
  ) async {
    final harness = await open(tester, history: [progress(1, title: 'Hapus')]);
    await openWhole(tester);
    await tester.drag(find.text('Hapus'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Hapus'), findsNothing);
    expect(find.text('Dihapus dari riwayat.'), findsOneWidget);
    expect(harness.library.removed, ['${ref(1).id}|2.0']);
  });

  testWidgets('the undo puts the history row back', (tester) async {
    final harness = await open(
      tester,
      history: [progress(1, title: 'Kembali')],
    );
    await openWhole(tester);
    await tester.drag(find.text('Kembali'), const Offset(600, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('toast-action')));
    await tester.pumpAndSettle();
    expect(harness.library.saved.single.title, 'Kembali');
  });

  testWidgets('removing a favorite hides it and the undo brings it back', (
    tester,
  ) async {
    final harness = await open(
      tester,
      favorites: [favorite(4, title: 'Lepas')],
    );
    await tester.longPress(find.text('Lepas'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus dari Disimpan?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(find.text('Lepas'), findsNothing);
    expect(find.text('Dihapus dari Disimpan.'), findsOneWidget);
    expect(harness.library.favoriteResult, isEmpty);
    await tester.tap(find.byKey(const Key('toast-action')));
    await tester.pumpAndSettle();
    expect(harness.library.favoriteResult.single.title, 'Lepas');
    expect(find.text('Lepas'), findsOneWidget);
  });

  testWidgets('delete all asks first and does nothing when cancelled', (
    tester,
  ) async {
    final harness = await open(tester, history: [progress(1, title: 'Tetap')]);
    await openWhole(tester);
    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua riwayat?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-cancel')));
    await tester.pumpAndSettle();
    expect(harness.library.cleared, isEmpty);
    expect(find.text('Tetap'), findsOneWidget);
  });

  testWidgets('delete all clears only this kind once confirmed', (
    tester,
  ) async {
    final harness = await open(
      tester,
      history: [
        progress(1, title: 'Anime Satu'),
        progress(2, kind: MediaKindDto.manga, title: 'Manga Satu'),
      ],
    );
    await pickKind(tester, 'anime');
    await openWhole(tester);
    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(harness.library.cleared, ['history|anime']);
    expect(find.text('Anime Satu'), findsNothing);
    expect(find.text('Belum ada riwayat di sini.'), findsOneWidget);
    expect(harness.library.historyResult.single.title, 'Manga Satu');
  });

  testWidgets('a finished item reads Selesai with a full bar', (tester) async {
    await open(tester, history: [progress(1, completed: true)]);
    expect(find.text('Episode 2 · Selesai'), findsOneWidget);
    final bar = tester.widget<FractionallySizedBox>(
      find.byKey(const Key('resume-done')),
    );
    expect(bar.widthFactor, 1);
  });

  testWidgets('the bin removes one row and the back button closes the list', (
    tester,
  ) async {
    final harness = await open(
      tester,
      history: [
        progress(1, title: 'Buang'),
        progress(2, title: 'Simpan'),
      ],
    );
    await openWhole(tester);
    await tester.tap(find.bySemanticsLabel('Hapus Buang dari riwayat'));
    await tester.pumpAndSettle();
    expect(harness.library.removed, ['${ref(1).id}|2.0']);
    expect(find.text('Buang'), findsNothing);
    expect(find.text('Simpan'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('close-history')), findsNothing);
    expect(find.text('Riwayat'), findsOneWidget);
  });
}
