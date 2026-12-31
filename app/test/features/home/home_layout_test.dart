import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/home/hero/home_hero.dart';
import 'package:kolektaku/features/home/home_mix.dart';
import 'package:kolektaku/features/home/rank_tile.dart';
import 'package:kolektaku/features/home/ranks_shelf.dart';
import 'package:kolektaku/features/search/search_scope.dart';
import 'package:kolektaku/features/search/search_seed.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/widgets/see_all_button.dart';

import '../../support/fake_film_gateway.dart';
import 'home_support.dart';

void main() {
  testWidgets('the rows follow the order of the design', (tester) async {
    await openHome(
      tester,
      prepare: (harness) {
        harness.films.cards = [filmNamed('Dune: Part Two', dune)];
        harness.library.continueResult = [
          progress(MediaKindDto.anime, 'Lanjutan anime'),
        ];
        harness.catalog.onHome = (kind) async => homeOf(switch (kind) {
          MediaKindDto.anime => 'A',
          MediaKindDto.manga => 'M',
          MediaKindDto.novel => 'N',
        });
      },
    );
    double? above;
    for (final title in [
      'Lanjutkan',
      'Anime sedang ramai',
      'Peringkat teratas',
      'Film sedang ramai',
      'Series sedang ramai',
      'Komik paling populer',
      'Novel sedang ramai',
    ]) {
      final top = tester.getTopLeft(find.text(title)).dy;
      if (above != null) expect(top, greaterThan(above), reason: title);
      above = top;
    }
  });

  testWidgets('the novel row closes the home', (tester) async {
    await openHome(
      tester,
      prepare: (harness) =>
          harness.catalog.onHome = (kind) async =>
              homeOf(kind == MediaKindDto.novel ? 'N' : 'A'),
    );
    final novel = tester.getTopLeft(find.text('Novel sedang ramai')).dy;
    final comics = tester.getTopLeft(find.text('Komik paling populer')).dy;
    expect(novel, greaterThan(comics));
  });

  testWidgets('without novels there is no novel rail', (tester) async {
    await openHome(
      tester,
      prepare: (harness) => harness.catalog.onHome = (kind) async =>
          kind == MediaKindDto.novel
          ? const HomeDto(sections: [], notices: [])
          : homeOf('A'),
    );
    expect(find.textContaining('Novel '), findsNothing);
    expect(find.text('Anime sedang ramai'), findsOneWidget);
  });

  testWidgets('a failing novel feed leaves the rest of the home alone', (
    tester,
  ) async {
    await openHome(
      tester,
      prepare: (harness) => harness.catalog.onHome = (kind) async {
        if (kind == MediaKindDto.novel) throw StateError('down');
        return homeOf('A');
      },
    );
    expect(find.textContaining('Novel '), findsNothing);
    expect(find.text('Peringkat teratas'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets('liking anime puts its row right above the rankings', (
    tester,
  ) async {
    await openHome(tester);
    final anime = tester.getTopLeft(find.text('Anime sedang ramai')).dy;
    final ranks = tester.getTopLeft(find.text('Peringkat teratas')).dy;
    final comics = tester.getTopLeft(find.text('Komik paling populer')).dy;
    expect(anime, lessThan(ranks));
    expect(ranks, lessThan(comics));
  });

  testWidgets('the rankings hold nine titles and open the tapped one', (
    tester,
  ) async {
    final harness = await openHome(tester);
    final shelf = tester.widget<RanksShelf>(find.byType(RanksShelf));
    expect(shelf.ranked, hasLength(9));
    final first = find.byType(RankTile).first;
    await tester.ensureVisible(first);
    await tester.pump();
    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.detail);
  });

  testWidgets('liking manga moves comics to the front and fills the hero', (
    tester,
  ) async {
    await openHome(tester, focus: HomeFocusDto.manga);
    final comics = tester.getTopLeft(find.text('Komik paling populer')).dy;
    final ranks = tester.getTopLeft(find.text('Peringkat teratas')).dy;
    final anime = tester.getTopLeft(find.text('Anime sedang ramai')).dy;
    expect(comics, lessThan(ranks));
    expect(ranks, lessThan(anime));
    expect(find.text('Mulai baca'), findsOneWidget);
    expect(find.text('Mulai nonton'), findsNothing);
  });

  testWidgets('a title in two lists is ranked only once', (tester) async {
    await openHome(
      tester,
      prepare: (harness) => harness.catalog.onHome = (kind) async {
        final home = homeOf(kind == MediaKindDto.manga ? 'M' : 'A');
        return HomeDto(
          sections: [
            home.sections.first,
            HomeSectionDto(id: 'popular', cards: home.sections.first.cards),
          ],
          notices: const [],
        );
      },
    );
    final shelf = tester.widget<RanksShelf>(find.byType(RanksShelf));
    final keys = {for (final one in shelf.ranked) cardKey(one.kind, one.card)};
    expect(keys, hasLength(shelf.ranked.length));
  });

  testWidgets('genres live on the title page and in search, not here', (
    tester,
  ) async {
    final harness = await openHome(tester);
    expect(find.textContaining('Jelajahi genre'), findsNothing);
    expect(harness.catalog.coverAsks, isEmpty);
  });

  testWidgets('every row can be opened whole in search', (tester) async {
    final harness = await openHome(
      tester,
      prepare: (harness) =>
          harness.films.cards = [filmNamed('Dune: Part Two', dune)],
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeHero)),
    );
    final all = find.byWidgetPredicate(
      (one) => one is SeeAllButton && one.title == 'Film sedang ramai',
    );
    await tester.ensureVisible(all);
    await tester.pump();
    await tester.tap(all);
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.search);
    expect(container.read(searchSeedProvider)!.only, SearchScope.film);
  });
}
