import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import 'home_support.dart';

int firstAsk(List<(MediaKindDto, HomePartDto, bool)> asks, MediaKindDto kind) =>
    asks.indexWhere((ask) => ask.$1 == kind);

void main() {
  testWidgets('novels are asked only after anime and comics', (tester) async {
    final harness = await openHome(tester);
    final asks = harness.catalog.partAsks;
    final novel = firstAsk(asks, MediaKindDto.novel);
    expect(novel, greaterThan(firstAsk(asks, MediaKindDto.anime)));
    expect(novel, greaterThan(firstAsk(asks, MediaKindDto.manga)));
    expect(novel, greaterThanOrEqualTo(0));
  });

  testWidgets('genre covers wait for the first painted home screen', (
    tester,
  ) async {
    final harness = await openHome(tester);
    expect(harness.catalog.coverAsks, isNotEmpty);
    expect(harness.catalog.homeCalls, greaterThanOrEqualTo(2));
  });

  testWidgets('leaving the app refreshes parts that went stale', (
    tester,
  ) async {
    final harness = await openHome(
      tester,
      prepare: (harness) => harness.catalog.answerFresh = false,
    );
    final before = harness.catalog.partAsks.length;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    expect(harness.catalog.partAsks.length, greaterThan(before));
    expect(
      harness.catalog.partAsks.skip(before).every((ask) => !ask.$3),
      isTrue,
    );
  });

  testWidgets('leaving the app leaves fresh parts alone', (tester) async {
    final harness = await openHome(tester);
    final before = harness.catalog.partAsks.length;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pumpAndSettle();
    expect(harness.catalog.partAsks.length, before);
  });
}
