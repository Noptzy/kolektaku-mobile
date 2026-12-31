import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/home/hero/home_hero.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'home_support.dart';

void main() {
  testWidgets(
    'there is no search bar, no camera and no title on the home page',
    (tester) async {
      await openHome(tester);
      expect(find.text('Cari anime'), findsNothing);
      expect(find.text('Cari manga'), findsNothing);
      expect(find.bySemanticsLabel('Cari dari gambar'), findsNothing);
      expect(find.text('Kolektaku'), findsNothing);
    },
  );

  testWidgets('the hero mixes anime and manga', (tester) async {
    await openHome(tester);
    final hero = tester.widget<HomeHero>(find.byType(HomeHero));
    expect(hero.items, hasLength(7));
    expect(
      {for (final item in hero.items) item.kind},
      {TitleKind.anime, TitleKind.manga},
    );
    expect(find.text('Mulai nonton'), findsOneWidget);
    expect(find.byKey(const Key('hero-place')), findsOneWidget);
    expect(find.text('Rating tertinggi minggu ini'), findsOneWidget);
  });

  testWidgets('the hero starts with the favored kind', (tester) async {
    await openHome(tester);
    expect(find.text('Mulai nonton'), findsOneWidget);
    final hero = tester.widget<HomeHero>(find.byType(HomeHero));
    expect(hero.items.first.kind, TitleKind.anime);
  });

  testWidgets('without history there is no resume rail', (tester) async {
    await openHome(tester);
    expect(find.text('Lanjutkan'), findsNothing);
  });

  testWidgets('history of both kinds shares one resume rail', (tester) async {
    await openHome(
      tester,
      prepare: (harness) {
        harness.library.continueResult = [
          progress(MediaKindDto.anime, 'Lanjutan anime', updated: 5),
          progress(MediaKindDto.manga, 'Lanjutan manga', updated: 9, id: 78),
        ];
      },
    );
    expect(find.text('Lanjutkan'), findsOneWidget);
    expect(find.text('Lanjutan anime'), findsOneWidget);
    expect(find.text('Lanjutan manga'), findsOneWidget);
  });

  testWidgets('tapping a resume card reads on, holding it opens the title', (
    tester,
  ) async {
    final harness = await openHome(
      tester,
      prepare: (harness) {
        harness.library.continueResult = [
          progress(MediaKindDto.manga, 'Lanjutan manga'),
        ];
      },
    );
    await tester.tap(find.text('Lanjutan manga'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.read);
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await tester.pumpAndSettle();
    await tester.longPress(find.text('Lanjutan manga'));
    await tester.pumpAndSettle();
    final request = harness.visits.last.extra! as DetailRequest;
    expect(request.kind, MediaKindDto.manga);
  });

  testWidgets('the hero button plays the first episode', (tester) async {
    final harness = await openHome(tester);
    await tester.tap(find.text('Mulai nonton'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.watch);
    expect((harness.visits.single.extra! as WatchRequest).episode, 1);
  });

  testWidgets('the hero words open the title with the right kind', (
    tester,
  ) async {
    final harness = await openHome(tester);
    await tester.tap(find.byKey(const Key('hero-title')));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.detail);
    expect(
      (harness.visits.single.extra! as DetailRequest).kind,
      MediaKindDto.anime,
    );
  });
}
