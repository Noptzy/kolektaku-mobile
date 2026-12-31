import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/widgets/season_carousel/season_carousel.dart';

import '../../support/screen_harness.dart';
import 'detail_opening.dart';
import 'detail_support.dart';

MediaSummaryDto _season(int id) =>
    summary(id: id, title: 'Musim $id', year: 2010 + id, format: 'TV');

RelationDto _link(String type, int id) =>
    RelationDto(relationType: type, media: _season(id));

SeasonCarousel<BigInt> _row(WidgetTester tester) =>
    tester.widget(find.byType(SeasonCarousel<BigInt>));

List<int> _listed(WidgetTester tester) => [
  for (final option in _row(tester).options) option.value.toInt(),
];

final _view = catalogView(
  head: detail(
    head: _season(4),
    relations: [_link('PREQUEL', 3), _link('SEQUEL', 5)],
    episodes: told(12),
  ),
);

void _everySeason(ScreenHarness harness) =>
    harness.catalog.chainResult = [for (var id = 1; id <= 9; id++) _season(id)];

void main() {
  testWidgets('every season is listed without opening any of them', (
    tester,
  ) async {
    final opened = await open(tester, view: _view, prepare: _everySeason);
    await scrollTo(tester, find.byType(SeasonCarousel<BigInt>));
    expect(_listed(tester), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(_row(tester).selected, BigInt.from(4));
    expect(opened.harness.catalog.chainAsks, hasLength(1));
  });

  testWidgets('the neighbours are shown until the rest is known', (
    tester,
  ) async {
    final gate = Completer<void>();
    await open(
      tester,
      view: _view,
      prepare: (harness) {
        _everySeason(harness);
        harness.catalog.chainGate = gate;
      },
    );
    await scrollTo(tester, find.byType(SeasonCarousel<BigInt>));
    expect(_listed(tester), [3, 4, 5]);
    gate.complete();
    await tester.pumpAndSettle();
    expect(_listed(tester), [1, 2, 3, 4, 5, 6, 7, 8, 9]);
    expect(_row(tester).selected, BigInt.from(4));
    expect(find.byKey(const Key('season-4')), findsOneWidget);
  });
}
