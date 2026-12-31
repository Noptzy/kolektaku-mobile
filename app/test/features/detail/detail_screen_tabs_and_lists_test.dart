import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/folk/folk_tile.dart';
import 'package:kolektaku/features/detail/units/number_tile.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/library.dart';

import 'detail_opening.dart';
import 'detail_support.dart';

void main() {
  group('sections', () {
    testWidgets('a character without a voice actor shows only its own side', (
      tester,
    ) async {
      await open(
        tester,
        view: catalogView(
          head: detail(
            characters: [
              CharacterDto(
                id: BigInt.one,
                name: 'Taki',
                role: 'SUPPORTING',
                voiceActors: const [],
              ),
            ],
          ),
        ),
      );
      await scrollTo(tester, find.text('Taki'));
      expect(find.byType(FolkPair), findsNothing);
    });
    testWidgets('info lists the facts in Indonesian', (tester) async {
      await open(tester);
      await scrollTo(tester, find.text('Musim panas 2016'));
      expect(
        find.textContaining('CoMix Wave Films', findRichText: true),
        findsWidgets,
      );
      expect(find.text('26 Agu 2016'), findsOneWidget);
      expect(find.text('1 episode'), findsOneWidget);
    });
    testWidgets('related titles sit on their own shelf', (tester) async {
      await open(
        tester,
        view: catalogView(
          head: detail(
            relations: [
              RelationDto(
                relationType: 'SEQUEL',
                media: summary(id: 50, title: 'Lanjutan Film'),
              ),
            ],
          ),
        ),
      );
      await scrollTo(tester, find.text('Lanjutan Film'));
      expect(find.text('Terkait'), findsOneWidget);
      expect(find.text('Lanjutan Film'), findsWidgets);
    });
    testWidgets('sections without data leave no heading behind', (
      tester,
    ) async {
      await open(tester);
      await scrollTo(tester, find.text('Di balik layar'));
      expect(find.text('Karakter'), findsNothing);
      expect(find.text('Terkait'), findsNothing);
      expect(find.text('Mirip dengan ini'), findsNothing);
    });
  });
  group('long lists', () {
    testWidgets('are cut in parts of a hundred', (tester) async {
      await open(tester, unitCount: 120);
      await scrollTo(tester, find.text('1-100'));
      expect(find.text('101-120'), findsOneWidget);
      await tester.tap(find.text('101-120'));
      await tester.pumpAndSettle();
      await scrollTo(tester, find.text('Judul 101'));
      expect(find.text('Judul 101'), findsOneWidget);
    });

    testWidgets('jumping to a number opens its window and goes to it', (
      tester,
    ) async {
      await open(tester, unitCount: 120);
      await scrollTo(tester, find.byKey(const Key('episode-jump')));
      await tester.enterText(find.byType(EditableText), '75');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(find.text('Judul 75').hitTestable(), findsOneWidget);
    });

    testWidgets('jumping to a number that is not there says so', (
      tester,
    ) async {
      await open(tester, unitCount: 120);
      await scrollTo(tester, find.byKey(const Key('episode-jump')));
      await tester.enterText(find.byType(EditableText), '999');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(find.text('Nomor itu tidak ada di daftar.'), findsOneWidget);
    });

    testWidgets('the order switch puts the newest first and is remembered', (
      tester,
    ) async {
      final opened = await open(tester);
      await scrollTo(tester, find.text('Terlama dulu'));
      await tester.tap(find.text('Terlama dulu'));
      await tester.pumpAndSettle();
      expect(opened.harness.library.order, UnitOrderDto.desc);
      expect(find.text('Terbaru dulu'), findsOneWidget);
    });

    testWidgets('a short list shows no windows or jump box', (tester) async {
      await open(tester);
      await scrollTo(tester, find.text('12 episode'));
      expect(find.byKey(const Key('episode-jump')), findsNothing);
    });

    testWidgets('a list without titles or pictures becomes a number board', (
      tester,
    ) async {
      final opened = await open(tester, view: catalogView(), unitCount: 120);
      await scrollTo(tester, find.byKey(const Key('episode-ranges')));
      expect(find.byType(NumberTile), findsWidgets);
      await tester.enterText(find.byType(EditableText), '999');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      expect(find.text('Hanya ada 1–120'), findsOneWidget);
      await tester.enterText(find.byType(EditableText), '75');
      await tester.testTextInput.receiveAction(TextInputAction.go);
      await tester.pumpAndSettle();
      final watch = opened.harness.visits.single.extra! as WatchRequest;
      expect(watch.episode, 75);
    });
  });
}
