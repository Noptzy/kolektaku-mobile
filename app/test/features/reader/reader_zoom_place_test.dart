import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/reader/page_image.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/decode.dart';
import 'reader_harness.dart';

const _spot = Offset(150, 520);

typedef _Held = ({Key page, Offset part, double wide});

_Held _under(WidgetTester tester, Offset spot) {
  for (final page in tester.widgetList<PageImage>(find.byType(PageImage))) {
    final rect = tester.getRect(find.byKey(page.key!));
    if (!rect.contains(spot)) continue;
    final into = spot - rect.topLeft;
    return (
      page: page.key!,
      part: Offset(into.dx / rect.width, into.dy / rect.height),
      wide: rect.width,
    );
  }
  throw StateError('no page at $spot');
}

void _expectSame(_Held now, _Held before) {
  expect(now.page, before.page);
  expect(now.part.dx, closeTo(before.part.dx, 0.01));
  expect(now.part.dy, closeTo(before.part.dy, 0.01));
}

Future<void> _read(WidgetTester tester, double far) async {
  await tester.drag(find.byType(ListView), Offset(0, -far));
  await tester.pump(const Duration(milliseconds: 300));
  await decoded(tester);
  await tester.pump(const Duration(milliseconds: 300));
}

Future<(TestGesture, TestGesture)> _twoFingers(WidgetTester tester) async => (
  await tester.startGesture(_spot - const Offset(40, 0), pointer: 11),
  await tester.startGesture(_spot + const Offset(40, 0), pointer: 12),
);

Future<void> _spread(
  WidgetTester tester,
  (TestGesture, TestGesture) fingers, {
  double by = 40,
}) async {
  for (var step = 0; step < 4; step++) {
    await fingers.$1.moveBy(Offset(-by / 4, 0));
    await fingers.$2.moveBy(Offset(by / 4, 0));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _lift(
  WidgetTester tester,
  (TestGesture, TestGesture) fingers,
) async {
  await fingers.$1.up();
  await fingers.$2.up();
  await tester.pump(const Duration(milliseconds: 300));
  await decoded(tester);
}

void main() {
  for (final far in [0.0, 500.0, 2400.0]) {
    testWidgets('the drawing under the fingers stays there after $far', (
      tester,
    ) async {
      await ReaderHarness().open(tester);
      if (far > 0) await _read(tester, far);
      final before = _under(tester, _spot);
      final fingers = await _twoFingers(tester);
      await _spread(tester, fingers);
      _expectSame(_under(tester, _spot), before);
      expect(_under(tester, _spot).wide, closeTo(before.wide * 2, 1));
      await _lift(tester, fingers);
      _expectSame(_under(tester, _spot), before);
    });
  }

  testWidgets('zooming out again ends where it began', (tester) async {
    await ReaderHarness().open(tester);
    await _read(tester, 900);
    final before = _under(tester, _spot);
    final fingers = await _twoFingers(tester);
    await _spread(tester, fingers);
    await _spread(tester, fingers, by: -40);
    await _lift(tester, fingers);
    _expectSame(_under(tester, _spot), before);
    expect(_under(tester, _spot).wide, closeTo(before.wide, 1));
  });

  testWidgets('a second finger stops the scroll the first one began', (
    tester,
  ) async {
    await ReaderHarness().open(tester);
    await _read(tester, 900);
    final first = await tester.startGesture(
      _spot + const Offset(-40, 80),
      pointer: 11,
    );
    for (var step = 0; step < 4; step++) {
      await first.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    final second = await tester.startGesture(
      _spot + const Offset(40, 0),
      pointer: 12,
    );
    await tester.pump(const Duration(milliseconds: 16));
    final before = _under(tester, _spot);
    await _spread(tester, (first, second));
    _expectSame(_under(tester, _spot), before);
    await _lift(tester, (first, second));
  });

  testWidgets('one page at a time also zooms where the fingers are', (
    tester,
  ) async {
    await ReaderHarness().open(
      tester,
      look: (view: ComicViewDto.single, leftward: false),
    );
    final before = _under(tester, _spot);
    final first = await tester.startGesture(
      _spot - const Offset(70, 0),
      pointer: 11,
    );
    await first.moveBy(const Offset(30, 0));
    await tester.pump(const Duration(milliseconds: 16));
    final second = await tester.startGesture(
      _spot + const Offset(40, 0),
      pointer: 12,
    );
    await tester.pump(const Duration(milliseconds: 16));
    await _spread(tester, (first, second));
    _expectSame(_under(tester, _spot), before);
    expect(_under(tester, _spot).wide, closeTo(before.wide * 2, 1));
    await _lift(tester, (first, second));
    _expectSame(_under(tester, _spot), before);
  });

  testWidgets('pinching never counts as a tap', (tester) async {
    await ReaderHarness().open(tester);
    double counter() => tester
        .widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.byKey(const Key('page-counter')),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        )
        .opacity;
    final before = counter();
    final still = await tester.startGesture(_spot, pointer: 11);
    final moving = await tester.startGesture(
      _spot + const Offset(60, 0),
      pointer: 12,
    );
    await moving.moveBy(const Offset(60, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await _lift(tester, (still, moving));
    expect(counter(), before);
  });
}
