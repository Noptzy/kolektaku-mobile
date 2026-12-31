import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/reader/page_image.dart';
import 'package:kolektaku/features/reader/quiet_bars.dart';

import 'reader_harness.dart';
import 'reader_input.dart';

double pageWidth(WidgetTester tester) =>
    tester.getRect(find.byType(PageImage).first).width;

void main() {
  group('scrolling on a wide screen', () {
    testWidgets('a page is never wider than comfortable and sits centred', (
      tester,
    ) async {
      await ReaderHarness().open(tester, size: wideScreen);
      final page = tester.getRect(find.byType(PageImage).first);
      expect(page.width, 756);
      expect(page.center.dx, 720);
    });

    testWidgets('the space beside the page scrolls too', (tester) async {
      await ReaderHarness().open(tester, size: wideScreen);
      await tester.dragFrom(const Offset(60, 700), const Offset(0, -500));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(find.byType(PageImage).first).dy, isNegative);
    });

    testWidgets('control and plus or the wheel change the size', (
      tester,
    ) async {
      await ReaderHarness().open(tester, size: wideScreen);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await press(tester, LogicalKeyboardKey.equal);
      expect(pageWidth(tester), closeTo(756 * 1.25, 0.01));
      await wheel(tester, 120);
      expect(pageWidth(tester), closeTo(756, 0.01));
      expect(tester.getTopLeft(find.byType(PageImage).first).dy, 0);
      await wheel(tester, 120);
      expect(pageWidth(tester), closeTo(756 * 0.8, 0.01));
      await press(tester, LogicalKeyboardKey.digit0);
      expect(pageWidth(tester), closeTo(756, 0.01));
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    });

    testWidgets('resizing the window keeps the page that was read', (
      tester,
    ) async {
      final harness = ReaderHarness(pageCount: 8, resume: 4);
      await harness.open(tester, size: wideScreen);
      expect(counter(tester), '5 / 8');
      tester.view.physicalSize = const Size(1000, 620);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(counter(tester), '5 / 8');
    });

    testWidgets('space moves on almost a whole screen', (tester) async {
      await ReaderHarness(pageCount: 8).open(tester, size: wideScreen);
      await press(tester, LogicalKeyboardKey.space);
      expect(tester.getTopLeft(find.byType(PageImage).first).dy, isNegative);
    });
  });

  testWidgets('the position bar goes to the page it is pressed at', (
    tester,
  ) async {
    await ReaderHarness(pageCount: 9).open(tester, size: wideScreen);
    final bar = tester.getRect(find.byKey(const Key('reader-range')));
    await tester.tapAt(bar.center);
    await tester.pump(const Duration(milliseconds: 300));
    expect(counter(tester), '5 / 9');
  });

  testWidgets('with a mouse the bars rest and wake on their own', (
    tester,
  ) async {
    await ReaderHarness().open(tester, size: wideScreen);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: const Offset(700, 400));
    await mouse.moveTo(const Offset(720, 450));
    await tester.pump(barsCalm + const Duration(milliseconds: 300));
    expect(_shown(tester), 0);
    await mouse.moveTo(const Offset(760, 500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(_shown(tester), 1);
    await tester.pump(const Duration(milliseconds: 400));
    await mouse.moveTo(tester.getCenter(find.byKey(const Key('back'))));
    await tester.pump(barsCalm * 2);
    expect(_shown(tester), 1);
  });
}

double _shown(WidgetTester tester) {
  final fade = find.ancestor(
    of: find.byKey(const Key('back')),
    matching: find.byType(AnimatedOpacity),
  );
  return tester.widget<AnimatedOpacity>(fade.first).opacity;
}
