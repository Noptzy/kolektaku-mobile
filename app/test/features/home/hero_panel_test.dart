import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/library/save_title.dart';
import 'package:kolektaku/src/rust/dto/art.dart';

import '../../support/screen_shots.dart';
import 'hero_scene.dart';

void main() {
  setUpAll(loadDesignFonts);

  group('panel', () {
    testWidgets('the words and the art open the title, the button plays it', (
      tester,
    ) async {
      final opened = <String>[];
      final played = <String>[];
      await show(
        tester,
        onOpen: (item) => opened.add(item.card.title),
        onPlay: (item) => played.add(item.card.title),
      );
      await tester.tapAt(const Offset(200, 100));
      await tester.tap(shown(1));
      await tester.tap(find.byKey(const Key('hero-play')));
      expect(opened, ['Judul 1', 'Judul 1']);
      expect(played, ['Judul 1']);
    });

    testWidgets('saving fills the bookmark and says so', (tester) async {
      final harness = await show(tester);
      await tester.tap(find.bySemanticsLabel('Simpan ke Koleksi'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(harness.library.toggled.single.title, 'Judul 1');
      expect(find.text(savedMessage), findsOneWidget);
    });

    testWidgets('a logo that cannot be drawn leaves the title in words', (
      tester,
    ) async {
      await show(
        tester,
        prepare: (harness) => harness.art.anime[1] = const TitleArtDto(
          logo: TitleLogoDto(url: '', ratio: 2),
          wides: [],
          posters: [],
        ),
      );
      expect(find.byKey(const Key('hero-title')), findsOneWidget);
    });

    testWidgets('the story is told on a wide screen only', (tester) async {
      await show(tester);
      expect(find.byKey(const Key('hero-story')), findsNothing);
      await show(tester, size: const Size(1440, 900));
      expect(find.byKey(const Key('hero-story')), findsOneWidget);
    });

    testWidgets('large system text never overflows', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester, size: const Size(360, 640));
      expect(tester.takeException(), isNull);
      await show(tester, size: const Size(860, 500));
      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('a window that changes size keeps one picture list', (
    tester,
  ) async {
    await show(tester, size: const Size(1440, 900));
    for (final size in const [Size(500, 800), Size(1000, 700)]) {
      tester.view.physicalSize = size;
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(shown(1), findsOneWidget);
    }
  });
}
