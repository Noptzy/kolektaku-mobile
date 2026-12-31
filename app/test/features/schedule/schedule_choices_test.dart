import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/widgets/timeline/time_card.dart';
import 'package:kolektaku/widgets/timeline/time_label.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/library.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/error.dart';

import 'schedule_support.dart';
import '../../support/screen_shots.dart';
import 'schedule_screen_scene.dart';

void main() {
  setUpAll(loadDesignFonts);

  testWidgets('mine shows saved titles, films included', (tester) async {
    const film = FilmRefDto(kind: FilmKindDto.series, id: 3);
    await open(
      tester,
      prepare: (harness) => harness.library.favoriteResult = [
        FavoriteDto(
          reference: filmReference(film),
          kind: MediaKindDto.anime,
          title: 'Series 3',
          addedAtSecs: BigInt.one,
        ),
      ],
    );
    await tapToggle(tester, 'mine');
    expect(find.byType(TimeCard), findsOneWidget);
    expect(find.text('Series 3'), findsOneWidget);
  });

  testWidgets('nothing of mine says why, nothing at all says so too', (
    tester,
  ) async {
    await open(tester);
    await tapToggle(tester, 'mine');
    expect(find.text('Belum ada jadwal'), findsOneWidget);
    expect(find.textContaining('simpan atau tonton'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await open(tester, titles: const []);
    expect(find.text('Belum ada yang tercatat di sini.'), findsOneWidget);
  });

  testWidgets('without a film calendar its kinds are not offered', (
    tester,
  ) async {
    await open(tester, titles: [anime(1, DateTime(2026, 12, 30, 22))]);
    expect(find.text('Anime'), findsOneWidget);
    expect(find.text('Series'), findsNothing);
    expect(find.text('Film'), findsNothing);
  });

  testWidgets('a failure offers another try that works', (tester) async {
    final harness = await open(
      tester,
      prepare: (harness) => harness.schedule.failure = BridgeError(
        kind: BridgeErrorKind.unavailable,
        detail: 'x',
      ),
    );
    expect(find.byType(TimeCard), findsNothing);
    harness.schedule.failure = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('22.00'), findsNWidgets(6));
  });

  testWidgets('a card opens the page of its own kind', (tester) async {
    final harness = await open(
      tester,
      titles: [anime(7, DateTime(2026, 12, 30, 22)), series(3, today)],
    );
    await tester.tap(find.text('Anime 7'));
    await tester.pumpAndSettle();
    final request = harness.visits.single.extra! as DetailRequest;
    expect(request.reference.id, BigInt.from(7));
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Series 3'));
    await tester.pumpAndSettle();
    expect(harness.visits.last.path, Routes.film);
  });

  testWidgets('a lone title tells its story beside its picture', (
    tester,
  ) async {
    await open(
      tester,
      titles: [anime(1, DateTime(2026, 12, 30, 22), synopsis: 'Kisah pendek.')],
    );
    final picture = tester.getRect(find.byType(TimeCard));
    final story = tester.getRect(find.text('Kisah pendek.'));
    expect(story.left, picture.left + 173 + 14);
  });

  testWidgets('large text fits on both sizes', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final size in [const Size(360, 640), const Size(860, 600)]) {
      await open(tester, size: size);
      expect(tester.takeException(), isNull);
      expect(find.byType(TimeLabel), findsWidgets);
    }
  });
}
