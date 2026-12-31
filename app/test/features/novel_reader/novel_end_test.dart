import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/reading_paper.dart';
import 'package:kolektaku/features/novel_reader/novel_reading.dart';
import 'package:kolektaku/features/novel_reader/reading_look.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'novel_harness.dart';
import 'novel_screen_scene.dart';

void main() {
  testWidgets('with continuing off the end of the chapter asks', (
    tester,
  ) async {
    final harness = NovelHarness(blockCount: 8);
    await harness.open(tester, autoContinue: false);
    await tester.pump();
    await tester.drag(find.byType(ListView), const Offset(0, -9000));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Chapter 1 selesai'), findsOneWidget);
    await tester.tap(find.byKey(const Key('end-next')));
    await tester.pump();
    await tester.pump();
    expect(harness.opened.last, 2.0);
  });

  TextStyle prose(WidgetTester tester) => tester
      .widget<Text>(find.byKey(const Key('marked-paragraph')).first)
      .style!;

  Future<void> pick(WidgetTester tester, String setting, String option) async {
    final choice = find.descendant(
      of: find.byKey(Key('setting-$setting')),
      matching: find.byKey(Key('segment-$option')),
    );
    await tester.ensureVisible(choice);
    await tester.tap(choice);
    await tester.pumpAndSettle();
  }

  testWidgets('the look panel changes the page behind it and is kept', (
    tester,
  ) async {
    final harness = await NovelHarness().open(tester);
    final before = prose(tester);
    await tester.tap(find.byKey(const Key('reader-look')));
    await tester.pumpAndSettle();
    expect(find.text('Tampilan baca'), findsOneWidget);
    await pick(tester, 'readingSpacing', 'Renggang');
    await pick(tester, 'readingFace', 'Berkait');
    await pick(tester, 'readingPaper', 'Krem');
    final after = prose(tester);
    final tone = paperTone(ReadingPaperDto.cream);
    expect(after.height, greaterThan(before.height!));
    expect(after.fontFamily, 'serif');
    expect(after.color, tone.ink);
    final page = tester.widget<ColoredBox>(
      find
          .ancestor(
            of: find.byType(NovelReading),
            matching: find.byType(ColoredBox),
          )
          .first,
    );
    expect(page.color, tone.page);
    final kept = harness.settings.saves.last;
    expect(kept.readingSpacing, ReadingSpacingDto.loose);
    expect(kept.readingFace, ReadingFaceDto.serif);
    expect(kept.readingPaper, ReadingPaperDto.cream);
  });

  test('every step of the size and spacing is larger than the last', () {
    final sizes = [for (final size in ReadingSizeDto.values) fontSizeOf(size)];
    final lines = [
      for (final spacing in ReadingSpacingDto.values) lineHeightOf(spacing),
    ];
    expect(sizes, [...sizes]..sort());
    expect(lines, [...lines]..sort());
    expect(sizes.toSet(), hasLength(sizes.length));
  });

  testWidgets('dragging the line at the bottom moves through the chapter', (
    tester,
  ) async {
    await NovelHarness(blockCount: 60).open(tester);
    final range = tester.getRect(find.byKey(const Key('reader-range')));
    await tester.tapAt(Offset(range.left + range.width / 2, range.center.dy));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(paragraphNumber(1), findsNothing);
    expect(find.textContaining(RegExp(r'^(49|5\d)%$')), findsOneWidget);
  });

  testWidgets('the bars rest after a while and a tap wakes them', (
    tester,
  ) async {
    await NovelHarness().open(tester);
    double shown() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byKey(const Key('back')),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(shown(), 0);
    await tester.tapAt(const Offset(4, 400));
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    expect(shown(), 1);
  });

  testWidgets('a translation that failed says so once and shows the original', (
    tester,
  ) async {
    await NovelHarness(translationFailed: true).open(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Terjemahan belum bisa dimuat'), findsOneWidget);
    expect(paragraphNumber(1), findsOneWidget);
  });
}
