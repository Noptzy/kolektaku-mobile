import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/collection/collection_screen.dart';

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
    expect(find.text('Lanjut nonton'), findsOneWidget);
    expect(find.text('Favorit'), findsNothing);
    final row = find.byKey(const Key('history-time'));
    await tester.ensureVisible(row);
    await tester.tap(row);
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.filmWatch);
  });

  testWidgets('clearing the film history leaves nothing behind', (
    tester,
  ) async {
    final harness = await _open(tester);
    await tester.tap(find.byKey(const Key('clear-history')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-ok')));
    await tester.pumpAndSettle();
    expect(harness.films.watched, isEmpty);
    expect(find.text('Belum ada yang ditonton.'), findsOneWidget);
  });
}
