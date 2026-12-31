import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/features/films/film_home.dart';
import 'package:kolektaku/features/home/home_rows.dart';
import 'package:kolektaku/features/home/rank_tile.dart';
import 'package:kolektaku/features/home/ranks_shelf.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';

import '../../support/screen_harness.dart';
import '../../support/screen_shots.dart';

MediaCardDto scored(int id, double? score, {String? format}) => MediaCardDto(
  reference: sampleCard(id).reference,
  title: 'Judul $id',
  year: 2008,
  score: score,
  format: format,
  genres: const [],
  limited: false,
  sources: const [],
);

HomeDto homeWith(Map<String, List<MediaCardDto>> sections) => HomeDto(
  sections: [
    for (final MapEntry(key: id, value: cards) in sections.entries)
      HomeSectionDto(id: id, cards: cards),
  ],
  notices: const [],
);

Map<TitleKind, HomeDto?> everyKind() => {
  TitleKind.anime: homeWith({
    'trending': [scored(1, 8)],
    'popular': [scored(2, 9)],
  }),
  TitleKind.film: homeWith({
    'trending': [scored(3, 7)],
    seriesShelf: [scored(4, 9.5)],
  }),
  TitleKind.manga: homeWith({
    'trending': [scored(5, 6)],
    'popular': [scored(6, 6)],
  }),
  TitleKind.novel: homeWith({
    'trending': [scored(7, 5)],
  }),
};

void main() {
  setUpAll(loadDesignFonts);

  group('rows', () {
    test('follow the order of the design', () {
      final rows = homeRows(homes: everyKind(), focus: TitleKind.anime);
      expect(rows.map((row) => row.title), [
        'Anime sedang ramai',
        'Film sedang ramai',
        'Series sedang ramai',
        'Komik paling populer',
        'Novel sedang ramai',
      ]);
    });

    test('the favored kind moves to the front', () {
      List<TitleKind> kinds(TitleKind focus) => [
        for (final row in homeRows(homes: everyKind(), focus: focus)) row.kind,
      ];
      expect(kinds(TitleKind.manga).first, TitleKind.manga);
      expect(kinds(TitleKind.film).take(2), [TitleKind.film, TitleKind.film]);
      expect(kinds(TitleKind.novel), hasLength(5));
    });

    test('a row without cards is skipped or falls back to its other list', () {
      final rows = homeRows(
        homes: {
          TitleKind.anime: homeWith({
            'trending': [],
            'popular': [scored(1, 8)],
          }),
          TitleKind.manga: homeWith({}),
          TitleKind.novel: null,
        },
        focus: TitleKind.anime,
      );
      expect(rows.map((row) => row.title), ['Anime paling populer']);
    });
  });

  group('ranks', () {
    test('mix every kind by score, best first, without repeats', () {
      final homes = everyKind();
      homes[TitleKind.anime] = homeWith({
        'trending': [scored(1, 8), scored(2, 9)],
        'popular': [scored(2, 9)],
      });
      final ranked = bestRanked(homes);
      expect(ranked.map((one) => one.card.score), [9.5, 9, 8, 7, 6, 6, 5]);
      expect(ranked.first.kind, TitleKind.film);
    });

    test('titles without a score never rank and nine is the most', () {
      final ranked = bestRanked({
        TitleKind.anime: homeWith({
          'trending': [
            scored(50, null),
            for (var id = 1; id <= 12; id++) scored(id, 8),
          ],
        }),
      });
      expect(ranked, hasLength(rankedCount));
      expect(ranked.first.card.title, 'Judul 1');
    });

    test('the facts name the format, or the kind when there is none', () {
      expect(
        rankFacts(TitleKind.anime, scored(1, 8, format: 'TV')),
        '2008 · TV',
      );
      expect(rankFacts(TitleKind.manga, scored(1, 8)), '2008 · Komik');
    });
  });

  group('shelf', () {
    Future<List<RankedCard>> show(
      WidgetTester tester, {
      Size size = const Size(390, 844),
      int count = 9,
    }) async {
      final tapped = <RankedCard>[];
      await ScreenHarness().pump(
        tester,
        Align(
          alignment: Alignment.topLeft,
          child: RanksShelf(
            ranked: [
              for (var id = 1; id <= count; id++)
                (kind: TitleKind.anime, card: scored(id, 10 - id / 10)),
            ],
            onTap: tapped.add,
          ),
        ),
        size: size,
      );
      return tapped;
    }

    testWidgets('three rows of 88 fill a 330 wide column on a phone', (
      tester,
    ) async {
      await show(tester);
      final first = tester.getRect(find.byType(RankTile).first);
      expect(first.size, const Size(330, 88));
      final second = tester.getRect(find.byType(RankTile).at(1));
      expect(second.top - first.bottom, 2);
      expect(tester.getRect(find.byType(RankTile).at(3)).left, first.right + 8);
    });

    testWidgets('a wide screen shows three equal columns', (tester) async {
      await show(tester, size: const Size(1440, 900));
      final first = tester.getRect(find.byType(RankTile).first);
      expect(first.left, 124);
      expect(first.width, closeTo(421.33, 0.01));
      final last = tester.getRect(find.byType(RankTile).last);
      expect(last.right, closeTo(1412, 0.01));
    });

    testWidgets('a short list still reads and a tap reports its title', (
      tester,
    ) async {
      final tapped = await show(tester, count: 4);
      await tester.tap(find.text('Judul 2'));
      expect(tapped.single.card.title, 'Judul 2');
      expect(find.byType(RankTile), findsNWidgets(4));
    });

    testWidgets('large system text makes the rows taller, never overflows', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await show(tester);
      expect(tester.takeException(), isNull);
      final height = tester.getSize(find.byType(RankTile).first).height;
      expect(height, greaterThan(88));
    });
  });
}
