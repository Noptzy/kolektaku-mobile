import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/home/resume_rail.dart';
import 'package:kolektaku/features/home/resume_tile.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/screen_harness.dart';
import '../collection/collection_support.dart';

List<ProgressDto> mixed() => [
  progress(1, title: 'Tontonan Satu'),
  progress(2, kind: MediaKindDto.manga, title: 'Bacaan Dua'),
  progress(3, title: 'Tontonan Tiga'),
  progress(4, kind: MediaKindDto.novel, title: 'Novel Empat'),
];

void main() {
  group('ResumeRail', () {
    Future<List<ProgressDto>> show(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      List<ProgressDto>? titles,
    }) async {
      final opened = <ProgressDto>[];
      await ScreenHarness().pump(
        tester,
        Align(
          alignment: Alignment.topCenter,
          child: ResumeRail(
            items: mixed(),
            onOpen: opened.add,
            onHold: (item) => titles?.add(item),
          ),
        ),
        size: size,
      );
      return opened;
    }

    testWidgets('has the title and no kind filters beside it', (tester) async {
      await show(tester);
      expect(find.text('Lanjutkan'), findsOneWidget);
      for (final kind in ['anime', 'manga', 'novel']) {
        expect(find.byKey(Key('resume-filter-$kind')), findsNothing);
      }
    });

    testWidgets('lists the cards side by side in the order given', (
      tester,
    ) async {
      await show(tester);
      final first = tester.getTopLeft(find.text('Tontonan Satu')).dx;
      final second = tester.getTopLeft(find.text('Bacaan Dua')).dx;
      expect(second, greaterThan(first));
    });

    testWidgets('scrolling reaches the cards further along', (tester) async {
      await show(tester);
      expect(find.text('Novel Empat'), findsNothing);
      await tester.drag(find.byType(ListView), const Offset(-900, 0));
      await tester.pumpAndSettle();
      expect(find.text('Novel Empat'), findsOneWidget);
    });

    testWidgets('a card reports the progress it belongs to', (tester) async {
      final opened = await show(tester);
      await tester.drag(find.byType(ListView), const Offset(-320, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bacaan Dua'));
      expect(opened.single.title, 'Bacaan Dua');
      expect(opened.single.kind, MediaKindDto.manga);
    });

    testWidgets('a card is 256 wide, or 68 percent of a small phone', (
      tester,
    ) async {
      await show(tester);
      expect(tester.getSize(find.byType(ResumeTile).first).width, 256);
      await show(tester, size: const Size(360, 780));
      expect(
        tester.getSize(find.byType(ResumeTile).first).width,
        closeTo(244.8, 0.1),
      );
      await show(tester, size: const Size(1440, 900));
      expect(tester.getSize(find.byType(ResumeTile).first).width, 300);
    });

    testWidgets('holding a card opens its title instead', (tester) async {
      final titles = <ProgressDto>[];
      final opened = await show(tester, titles: titles);
      await tester.longPress(find.text('Tontonan Satu'));
      expect(titles.single.title, 'Tontonan Satu');
      expect(opened, isEmpty);
    });
  });
}
