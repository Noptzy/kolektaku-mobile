import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/reader/page_image.dart';
import 'package:kolektaku/features/reader/reader_look.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import 'reader_harness.dart';
import 'reader_input.dart';

const ReaderLook _single = (view: ComicViewDto.single, leftward: false);
const ReaderLook _double = (view: ComicViewDto.double, leftward: false);
const ReaderLook _manga = (view: ComicViewDto.double, leftward: true);

void main() {
  testWidgets('a whole page fits and the keys turn it', (tester) async {
    await ReaderHarness().open(tester, size: wideScreen, look: _single);
    expect(find.byType(ListView), findsNothing);
    expect(tester.getSize(find.byType(PageImage).first).height, 876);
    expect(counter(tester), '1 / 5');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(counter(tester), '2 / 5');
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(counter(tester), '1 / 5');
  });

  testWidgets('the wheel turns one page at a time', (tester) async {
    await ReaderHarness().open(tester, size: wideScreen, look: _single);
    await wheel(tester, 120);
    expect(counter(tester), '2 / 5');
  });

  testWidgets('a tap at the side turns, in the middle it hides the bars', (
    tester,
  ) async {
    await ReaderHarness().open(tester, look: _single);
    await tester.tapAt(const Offset(370, 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '2 / 5');
    await tester.tapAt(const Offset(20, 400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '1 / 5');
  });

  testWidgets('two pages open side by side', (tester) async {
    await ReaderHarness().open(tester, size: wideScreen, look: _double);
    expect(counter(tester), '1–2 / 5');
    final first = tester.getRect(find.byKey(const ValueKey('c1.0#0')));
    final second = tester.getRect(find.byKey(const ValueKey('c1.0#1')));
    expect(first.right, second.left);
    expect(first.right, 720);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(counter(tester), '3–4 / 5');
  });

  testWidgets('manga order starts right and the left key goes on', (
    tester,
  ) async {
    await ReaderHarness().open(tester, size: wideScreen, look: _manga);
    final first = tester.getRect(find.byKey(const ValueKey('c1.0#0')));
    expect(first.left, 720);
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(counter(tester), '3–4 / 5');
    await tester.tap(find.byKey(const Key('side-right')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '1–2 / 5');
  });

  testWidgets('a saved page opens on its own sheet', (tester) async {
    await ReaderHarness(resume: 3)
        .open(tester, size: wideScreen, look: _double);
    expect(counter(tester), '3–4 / 5');
  });

  testWidgets('changing the look keeps the page', (tester) async {
    final harness = ReaderHarness(pageCount: 8, resume: 4);
    await harness.open(tester, size: wideScreen);
    expect(counter(tester), '5 / 8');
    await tester.pumpWidget(harness.app(look: _single));
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '5 / 8');
    await tester.pumpWidget(harness.app(look: _double));
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '5–6 / 8');
    await tester.pumpWidget(harness.app());
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), endsWith('/ 8'));
    expect(find.byType(ListView), findsOneWidget);
  });

  testWidgets('after the last page comes the next chapter', (tester) async {
    final harness = ReaderHarness(pageCount: 2);
    await harness.open(tester, size: wideScreen, look: _single);
    await press(tester, LogicalKeyboardKey.arrowRight);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(find.text('Chapter 1 selesai'), findsOneWidget);
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(harness.opened, containsAllInOrder([1, 2]));
    expect(find.text('Chapter 2'), findsOneWidget);
    expect(counter(tester), '1 / 2');
  });
}
