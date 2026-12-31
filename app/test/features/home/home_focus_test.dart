import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/films/film_home.dart';
import 'package:kolektaku/features/home/home_mix.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/settings.dart';

import '../../support/fake_film_gateway.dart';
import 'home_support.dart';

HomeSectionDto _shelf(String id, String title, FilmRefDto film) =>
    HomeSectionDto(id: id, cards: [filmCard(filmNamed(title, film))]);

void main() {
  test('films lead the slides when they are the main kind', () {
    final films = HomeDto(
      sections: [
        _shelf('trending', 'Dune', dune),
        _shelf(seriesShelf, 'Breaking Bad', breakingBad),
      ],
      notices: const [],
    );
    final homes = {TitleKind.anime: homeOf('A'), TitleKind.film: films};
    final mixed = mixHero(homes: homes, focus: TitleKind.film);
    expect(mixed.map((item) => item.card.title), [
      'Dune',
      'Breaking Bad',
      'A rating 1',
      'A terbaru 1',
    ]);
    expect(mixed.first.label, 'Film sedang ramai');
    final side = mixHero(homes: homes, focus: TitleKind.anime);
    expect(side.last.kind, TitleKind.film);
  });

  test('novels fill the slides from their only list', () {
    final mixed = mixHero(
      homes: {TitleKind.novel: homeOf('N')},
      focus: TitleKind.novel,
    );
    expect(mixed, hasLength(4));
    expect(mixed.first.label, 'Novel populer');
  });

  test('the main kind comes first and every kind follows once', () {
    expect(homeOrder(TitleKind.manga).first, TitleKind.manga);
    expect(homeOrder(TitleKind.manga).toSet(), TitleKind.values.toSet());
    for (final focus in HomeFocusDto.values) {
      expect(focusKind(focus).name, focus.name);
    }
  });

  testWidgets('a film being watched can be resumed from home', (tester) async {
    final harness = await openHome(
      tester,
      focus: HomeFocusDto.film,
      prepare: (harness) {
        harness.films.cards = [filmNamed('Dune: Part Two', dune)];
        harness.films.watched = [watchedFilm(dune, updated: 5)];
      },
    );
    expect(find.text('Film sedang ramai'), findsWidgets);
    final tile = find.text('Judul tersimpan');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.filmWatch);
    final request = harness.visits.single.extra! as WatchRequest;
    expect(request.film!.reference, dune);
  });
}
