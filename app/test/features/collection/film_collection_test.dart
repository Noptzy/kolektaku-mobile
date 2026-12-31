import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/home/resume_tile.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import 'collection_support.dart';

Future<ScreenHarness> _open(WidgetTester tester) async {
  final harness = ScreenHarness();
  harness.films.watched = [
    watchedFilm(breakingBad, season: 1, episode: 3, updated: 9),
  ];
  await harness.pump(tester, const CollectionScreen());
  await pickKind(tester, 'film');
  return harness;
}

void main() {
  testWidgets('films have their own history that plays on', (tester) async {
    final harness = await _open(tester);
    expect(find.text('Disimpan'), findsNothing);
    await tester.tap(find.byType(ResumeTile));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.filmWatch);
  });

  testWidgets('a saved series is a film favorite and never an anime one', (
    tester,
  ) async {
    final card = filmCard(filmNamed('Breaking Bad', breakingBad));
    final harness = ScreenHarness();
    harness.library.favoriteResult = [
      FavoriteDto(
        reference: card.reference,
        kind: MediaKindDto.anime,
        title: card.title,
        addedAtSecs: BigInt.one,
      ),
    ];
    await harness.pump(tester, const CollectionScreen());
    await pickKind(tester, 'anime');
    expect(find.text('Breaking Bad'), findsNothing);
    await pickKind(tester, 'film');
    await tester.tap(find.text('Breaking Bad'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.film);
  });

  testWidgets('clearing the film history leaves nothing behind', (
    tester,
  ) async {
    final harness = await _open(tester);
    await openWhole(tester);
    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(harness.films.watched, isEmpty);
    expect(find.text('Belum ada riwayat di sini.'), findsOneWidget);
  });
}
