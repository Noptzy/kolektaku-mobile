import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/data/providers/settings_providers.dart';
import 'package:kolektaku/features/reader/reader_look.dart';
import 'package:kolektaku/features/reader/reader_look_panel.dart';
import 'package:kolektaku/features/reader/reader_zoom.dart';
import 'package:kolektaku/features/settings/settings_edit.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/screen_harness.dart';

const _wide = Size(1440, 900);

Future<(ScreenHarness, ReaderZoom)> _panel(
  WidgetTester tester, {
  Size size = _wide,
}) async {
  final harness = ScreenHarness();
  final zoom = ReaderZoom()..fit(0.5, least: leastWideZoom);
  addTearDown(zoom.dispose);
  await harness.pump(
    tester,
    Builder(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showReaderLook(context, zoom),
        child: const SizedBox.expand(key: Key('opener')),
      ),
    ),
    size: size,
  );
  await tester.tap(find.byKey(const Key('opener')));
  await tester.pumpAndSettle();
  return (harness, zoom);
}

void main() {
  test('two pages need a wide screen', () {
    final settings = defaultSettings.copyWith(comicView: ComicViewDto.double);
    expect(readerLookOf(settings, wide: true).view, ComicViewDto.double);
    expect(readerLookOf(settings, wide: false).view, ComicViewDto.single);
  });

  test('a page fills a phone and stays readable on a wide screen', () {
    expect(readerPageWidth(const Size(390, 844), wide: false), 390);
    expect(readerPageWidth(const Size(1533, 839), wide: true), lessThan(760));
    expect(readerPageWidth(const Size(2560, 1440), wide: true), 760);
  });

  testWidgets('the panel changes the way of reading', (tester) async {
    final (harness, _) = await _panel(tester);
    await tester.tap(find.text('2 halaman'));
    await tester.pumpAndSettle();
    expect(harness.settings.stored.comicView, ComicViewDto.double);
    await tester.tap(find.text('Ke kiri'));
    await tester.pumpAndSettle();
    expect(
      harness.settings.stored.comicDirection,
      ComicDirectionDto.rightToLeft,
    );
  });

  testWidgets('the size buttons step and the number resets', (tester) async {
    final (_, zoom) = await _panel(tester);
    await tester.tap(find.byKey(const Key('size-up')));
    await tester.pumpAndSettle();
    expect(zoom.zoom, 1.25);
    expect(find.text('125%'), findsOneWidget);
    await tester.tap(find.byKey(const Key('size-reset')));
    await tester.pumpAndSettle();
    expect(zoom.zoom, 1);
    for (var press = 0; press < 5; press++) {
      await tester.tap(find.byKey(const Key('size-down')), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(zoom.zoom, leastWideZoom);
  });

  testWidgets('a phone has no size row and no two pages', (tester) async {
    await _panel(tester, size: const Size(390, 844));
    expect(find.text('Cara baca'), findsOneWidget);
    expect(find.text('2 halaman'), findsNothing);
    expect(find.byKey(const Key('size-up')), findsNothing);
  });
}
