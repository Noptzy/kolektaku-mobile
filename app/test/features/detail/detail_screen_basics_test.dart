import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/watch/watch_request.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  testWidgets('shows the title, both names, meta, genres and synopsis', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Kimi no Na wa.'), findsOneWidget);
    expect(find.text('Your Name.'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('title-facts')),
        matching: find.text('Film'),
      ),
      findsOneWidget,
    );
    expect(find.text('Romansa'), findsOneWidget);
    expect(find.text('Dua remaja bertukar tubuh.'), findsOneWidget);
    expect(find.text('8.6'), findsOneWidget);
  });
  testWidgets('a note handed in with the request is shown on top', (
    tester,
  ) async {
    await open(tester, notice: 'Belum tersedia untuk ditonton.');
    expect(find.byKey(const Key('detail-notice')), findsOneWidget);
    expect(find.text('Belum tersedia untuk ditonton.'), findsOneWidget);
  });
  testWidgets('without a note there is no banner', (tester) async {
    await open(tester);
    expect(find.byKey(const Key('detail-notice')), findsNothing);
  });
  testWidgets('the synopsis folds and unfolds', (tester) async {
    await open(
      tester,
      view: catalogView(
        head: detail(description: List.filled(60, 'cerita').join(' ')),
      ),
    );
    expect(find.text('Selengkapnya'), findsOneWidget);
    await tester.tap(find.text('Selengkapnya'));
    await tester.pumpAndSettle();
    expect(find.text('Lebih sedikit'), findsOneWidget);
  });
  testWidgets('a short synopsis has nothing to unfold', (tester) async {
    await open(tester);
    expect(find.text('Selengkapnya'), findsNothing);
  });
  testWidgets('the main button of a film starts it', (tester) async {
    final opened = await open(tester);
    await tester.tap(find.text('Tonton'));
    await tester.pumpAndSettle();
    expect(opened.harness.visits.single.path, Routes.watch);
  });
  testWidgets('the main button of a series starts the first episode', (
    tester,
  ) async {
    final opened = await open(
      tester,
      view: catalogView(
        head: detail(head: summary(format: 'TV', units: 12)),
      ),
    );
    await tester.tap(find.text('Tonton'));
    await tester.pumpAndSettle();
    final watch = opened.harness.visits.single.extra! as WatchRequest;
    expect(watch.episode, 1);
    expect(watch.startAt, isNull);
  });
  testWidgets('the sticky button continues where watching stopped', (
    tester,
  ) async {
    await open(
      tester,
      view: catalogView(
        head: detail(head: summary(format: 'TV', units: 12)),
      ),
      prepare: (harness) =>
          harness.library.historyResult = [progress(5, position: 321)],
    );
    expect(find.text('Lanjut episode 5'), findsOneWidget);
  });
  testWidgets('pressing it opens the player at that moment and source', (
    tester,
  ) async {
    final opened = await open(
      tester,
      view: catalogView(
        head: detail(head: summary(format: 'TV', units: 12)),
      ),
      prepare: (harness) =>
          harness.library.historyResult = [progress(5, position: 321)],
    );
    await tester.tap(find.text('Lanjut episode 5'));
    await tester.pumpAndSettle();
    final visit = opened.harness.visits.single;
    expect(visit.path, Routes.watch);
    final watch = visit.extra! as WatchRequest;
    expect(watch.episode, 5);
    expect(watch.startAt, const Duration(seconds: 321));
    expect(watch.preferredSource, 'kura');
    expect(watch.title, 'Kimi no Na wa.');
  });
  testWidgets('tapping an episode row opens that episode', (tester) async {
    final opened = await open(tester);
    await scrollTo(tester, find.text('Judul 3'));
    await tester.tap(find.text('Judul 3'));
    await tester.pumpAndSettle();
    expect((opened.harness.visits.single.extra! as WatchRequest).episode, 3);
  });
  testWidgets('favorite toggles and says what happened', (tester) async {
    final opened = await open(tester);
    expect(find.bySemanticsLabel('Simpan ke Koleksi'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Simpan ke Koleksi'));
    await tester.pumpAndSettle();
    expect(opened.harness.library.toggled.single.title, 'Kimi no Na wa.');
    expect(find.bySemanticsLabel('Hapus dari Koleksi'), findsOneWidget);
    expect(find.text('Disimpan ke Koleksi'), findsOneWidget);
  });
  testWidgets('an episode already started shows its progress', (tester) async {
    await open(
      tester,
      prepare: (harness) =>
          harness.library.historyResult = [progress(2, position: 600)],
    );
    await scrollTo(tester, find.text('Judul 2'));
    expect(find.textContaining('sisa 10 mnt'), findsOneWidget);
  });
}
