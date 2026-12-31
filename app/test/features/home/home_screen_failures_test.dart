import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/error.dart';
import 'package:kolektaku/widgets/faded_art.dart';
import 'package:kolektaku/features/home/hero/home_hero.dart';

import 'home_support.dart';

BridgeError unavailable() =>
    BridgeError(kind: BridgeErrorKind.unavailable, detail: 'x');

void main() {
  testWidgets('a failure is never retried on its own', (tester) async {
    final harness = await openHome(
      tester,
      prepare: (harness) => harness.catalog.homeError = unavailable(),
    );
    final first = harness.catalog.homeCalls;
    await tester.pump(const Duration(seconds: 30));
    expect(harness.catalog.homeCalls, first);
    expect(first, 2);
  });

  testWidgets('when both kinds fail the page offers a retry', (tester) async {
    await openHome(
      tester,
      prepare: (harness) => harness.catalog.homeError = unavailable(),
    );
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(HomeHero), findsNothing);
  });

  testWidgets('one failing kind does not hide the other', (tester) async {
    await openHome(
      tester,
      prepare: (harness) => harness.catalog.onHome = (kind) async {
        if (kind == MediaKindDto.manga) throw unavailable();
        return homeOf('A');
      },
    );
    expect(find.text('Peringkat teratas'), findsOneWidget);
    expect(find.textContaining('Komik '), findsNothing);
    expect(find.text('Coba lagi'), findsNothing);
    expect(find.text('Mulai nonton'), findsOneWidget);
  });

  testWidgets('pulling down refreshes every feed', (tester) async {
    final harness = await openHome(tester);
    expect(harness.catalog.homeCalls, 3);
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(harness.catalog.homeCalls, 6);
    final forced = harness.catalog.partAsks.where((ask) => ask.$3);
    expect(
      forced.length,
      MediaKindDto.values.length * HomePartDto.values.length,
    );
  });

  testWidgets('a small phone gives the hero art 60 percent of its height', (
    tester,
  ) async {
    await openHome(tester, size: const Size(360, 780));
    final height = tester.getSize(find.byType(FadedArt)).height;
    expect(height, 780 * 0.6);
  });
}
