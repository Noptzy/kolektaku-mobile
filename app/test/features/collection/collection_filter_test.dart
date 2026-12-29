import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/collection/collection_filter.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import 'collection_support.dart';

ProgressDto _at(int id, String title, int updated, {bool completed = false}) {
  final base = progress(id, title: title, completed: completed);
  return ProgressDto(
    reference: base.reference,
    kind: base.kind,
    unitNumber: base.unitNumber,
    title: title,
    position: base.position,
    length: base.length,
    updatedAtSecs: BigInt.from(updated),
    completed: completed,
  );
}

Future<void> _filter(WidgetTester tester, String option) async {
  await tester.tap(find.byKey(const Key('open-filters')));
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text(option).last);
  await tester.tap(find.text(option).last);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('filter-apply')));
  await tester.pumpAndSettle();
}

void main() {
  group('arranging', () {
    final items = [
      _at(1, 'Beta', 5),
      _at(2, 'alfa', 9, completed: true),
      _at(3, 'Gama', 7),
    ];
    List<String> titles(CollectionFilter filter) => [
      for (final item in arrangeHistory(items, filter)) item.title,
    ];

    test('the newest comes first unless asked otherwise', () {
      expect(titles(const CollectionFilter()), ['alfa', 'Gama', 'Beta']);
      expect(titles(const CollectionFilter(order: CollectionOrder.oldest)), [
        'Beta',
        'Gama',
        'alfa',
      ]);
      expect(titles(const CollectionFilter(order: CollectionOrder.title)), [
        'alfa',
        'Beta',
        'Gama',
      ]);
    });

    test('finished and unfinished can be told apart', () {
      expect(titles(const CollectionFilter(state: HistoryState.finished)), [
        'alfa',
      ]);
      expect(titles(const CollectionFilter(state: HistoryState.unfinished)), [
        'Gama',
        'Beta',
      ]);
    });
  });

  test('a choice survives a change of kind and can be cleared', () {
    final filter = const CollectionFilter()
        .withChoice({'state': 'finished'})
        .withKind(TitleKind.manga);
    expect(filter.kind, TitleKind.manga);
    expect(filter.active.single.$1, 'Selesai');
    final cleared = filter.withChoice(filter.active.single.$2);
    expect(cleared.active, isEmpty);
    expect(cleared.kind, TitleKind.manga);
  });

  test('a film is told apart from an anime', () {
    expect(kindOfProgress(progress(1)), TitleKind.anime);
    expect(kindOfProgress(filmAsProgress(watchedFilm(dune))), TitleKind.film);
  });

  testWidgets('films stand between the other titles, newest first', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.library.historyResult = [
      _at(1, 'Anime Lama', 1),
      progress(2, kind: MediaKindDto.novel, title: 'Novel Kuno'),
    ];
    harness.films.watched = [watchedFilm(dune, updated: 9)];
    await harness.pump(tester, const CollectionScreen());
    final rows = find.byKey(const Key('history-time'));
    expect(rows, findsNWidgets(3));
    double top(String title) => tester.getTopLeft(find.text(title).last).dy;
    expect(top('Judul tersimpan'), lessThan(top('Anime Lama')));
    expect(top('Anime Lama'), lessThan(top('Novel Kuno')));
  });

  testWidgets('the filter keeps one part and shows how to undo it', (
    tester,
  ) async {
    await open(
      tester,
      history: [
        progress(1, title: 'Sudah', completed: true),
        progress(2, title: 'Belum'),
      ],
      favorites: [favorite(3, title: 'Kesayangan')],
    );
    await _filter(tester, 'Selesai');
    expect(find.text('Sudah'), findsOneWidget);
    expect(find.text('Belum'), findsNothing);
    expect(find.byKey(const Key('clear-history')), findsNothing);
    await tester.tap(find.byKey(const Key('active-Selesai')));
    await tester.pumpAndSettle();
    expect(find.text('Belum'), findsOneWidget);
    await _filter(tester, 'Riwayat');
    expect(find.text('Kesayangan'), findsNothing);
    expect(find.text('Sudah'), findsOneWidget);
  });

  testWidgets('clearing everything reaches every kind and the films', (
    tester,
  ) async {
    final harness = ScreenHarness();
    harness.library.historyResult = [progress(1, title: 'Anime')];
    harness.films.watched = [watchedFilm(dune)];
    await harness.pump(tester, const CollectionScreen());
    await tester.ensureVisible(find.byKey(const Key('clear-history')));
    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(harness.library.cleared, [
      for (final kind in MediaKindDto.values) 'history|${kind.name}',
    ]);
    expect(harness.films.watched, isEmpty);
  });
}
