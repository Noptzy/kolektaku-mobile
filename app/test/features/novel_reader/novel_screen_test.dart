import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/reader/reader_button.dart';

import 'novel_harness.dart';
import 'novel_screen_scene.dart';

void main() {
  testWidgets('the chapter opens as readable paragraphs under a titled bar', (
    tester,
  ) async {
    await NovelHarness().open(tester);
    expect(paragraphNumber(1), findsOneWidget);
    expect(find.textContaining('Mushoku Tensei'), findsOneWidget);
    expect(find.byKey(const Key('chapter-heading')), findsOneWidget);
    expect(find.text('0%'), findsOneWidget);
  });

  testWidgets('the list is lazy so far paragraphs are not built', (
    tester,
  ) async {
    await NovelHarness(blockCount: 200).open(tester);
    expect(paragraphNumber(1), findsOneWidget);
    expect(paragraphNumber(190), findsNothing);
  });

  testWidgets('a failure offers a retry and another source', (tester) async {
    final harness = NovelHarness(failFirst: true);
    await harness.open(tester);
    expect(find.byKey(const Key('novel-retry')), findsOneWidget);
    expect(find.byKey(const Key('novel-other-source')), findsOneWidget);
    expect(find.text('Coba sumber lain'), findsOneWidget);
    await tester.tap(find.byKey(const Key('novel-retry')));
    await tester.pump();
    await tester.pump();
    expect(paragraphNumber(1), findsOneWidget);
    expect(harness.loads, 2);
  });

  testWidgets('another source is asked for without the failing one', (
    tester,
  ) async {
    final harness = NovelHarness(failFirst: true);
    await harness.open(tester);
    await tester.tap(find.byKey(const Key('novel-other-source')));
    await tester.pump();
    await tester.pump();
    expect(harness.loads, 2);
  });

  testWidgets('scrolling saves where the reader is, counted from one', (
    tester,
  ) async {
    final harness = NovelHarness(blockCount: 60);
    await harness.open(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -2400));
    await tester.pumpAndSettle(const Duration(milliseconds: 400));
    final saved = harness.progress.saved;
    expect(saved, isNotEmpty);
    expect(saved.last.block, greaterThan(5));
    expect(saved.last.total, 60);
  });

  testWidgets('a saved place is where the chapter opens again', (tester) async {
    final harness = NovelHarness(blockCount: 60, resume: 25);
    await harness.open(tester);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final shown = paragraphNumber(26);
    expect(shown, findsOneWidget);
    final top = tester.getTopLeft(shown).dy;
    expect(top, lessThan(400));
    expect(paragraphNumber(1), findsNothing);
  });

  testWidgets(
    'an English chapter shows its translation and can show the original',
    (tester) async {
      await NovelHarness(translated: true).open(tester);
      expect(find.textContaining('Terjemahan paragraf 1.'), findsOneWidget);
      expect(find.text('Chapter 1 · Diterjemahkan otomatis'), findsOneWidget);
      await tester.tap(find.byKey(const Key('toggle-original')));
      await tester.pump();
      expect(find.textContaining('Asli paragraf 1.'), findsOneWidget);
      expect(find.text('Chapter 1 · Teks asli'), findsOneWidget);
    },
  );

  testWidgets('a chapter without a translation has no toggle', (tester) async {
    await NovelHarness().open(tester);
    expect(find.byKey(const Key('toggle-original')), findsNothing);
    expect(find.textContaining('Diterjemahkan'), findsNothing);
  });

  testWidgets('the next chapter opens from the bottom bar', (tester) async {
    final harness = NovelHarness();
    await harness.open(tester);
    await tester.pump();
    await tester.tap(find.byKey(const Key('next-chapter')));
    await tester.pump();
    await tester.pump();
    expect(harness.opened, [1.0, 2.0]);
  });

  testWidgets('the first chapter has no previous one', (tester) async {
    await NovelHarness().open(tester);
    await tester.pump();
    final previous = tester.widget<ReaderButton>(
      find.byKey(const Key('previous-chapter')),
    );
    expect(previous.onTap, isNull);
    final next = tester.widget<ReaderButton>(
      find.byKey(const Key('next-chapter')),
    );
    expect(next.onTap, isNotNull);
  });

  testWidgets('the end of the chapter flows into the next one', (tester) async {
    final harness = NovelHarness(blockCount: 8);
    await harness.open(tester);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -9000));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();
    expect(harness.opened, [1.0, 2.0]);
    expect(find.text('Chapter 1 selesai'), findsOneWidget);
    expect(find.byKey(const Key('end-next')), findsNothing);
  });
}
