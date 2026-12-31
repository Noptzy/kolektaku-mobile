import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:kolektaku/src/rust/dto/episodes.dart';

import 'watch_harness.dart';

const _desktop = Size(1440, 900);
const _panel = Key('watch-panel');

final _infos = {
  for (var i = 1; i <= 40; i++)
    i.toDouble(): EpisodeInfoDto(
      number: i.toDouble(),
      title: 'Nama $i',
      overview: 'Cerita $i.',
    ),
};

double _offset(WidgetTester tester) => tester
    .state<ScrollableState>(
      find
          .descendant(of: find.byKey(_panel), matching: find.byType(Scrollable))
          .first,
    )
    .position
    .pixels;

Future<void> _frames(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('the list starts at the top, also for a late episode', (
    tester,
  ) async {
    await WatchHarness(
      episode: 38,
      unitCount: 40,
      infos: _infos,
    ).open(tester, size: _desktop);
    await _frames(tester);
    expect(_offset(tester), 0);
  });

  testWidgets('a list cut in parts opens at the episode that plays', (
    tester,
  ) async {
    await WatchHarness(
      episode: 118,
      unitCount: 120,
      infos: _infos,
    ).open(tester, size: _desktop);
    await _frames(tester);
    expect(_offset(tester), greaterThan(500));
    expect(find.text('Sedang diputar').hitTestable(), findsOneWidget);
  });

  testWidgets('moving to another episode brings it into view', (tester) async {
    await WatchHarness(
      episode: 38,
      unitCount: 40,
      infos: _infos,
    ).open(tester, size: _desktop);
    await tester.tap(find.byKey(const Key('next-episode')));
    await _frames(tester);
    expect(_offset(tester), greaterThan(500));
    expect(find.text('Sedang diputar'), findsOneWidget);
  });
}
