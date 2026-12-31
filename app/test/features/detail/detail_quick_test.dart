import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/detail/detail_screen.dart';
import 'package:kolektaku/features/watch/quick/quick_source.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';

import '../../support/screen_harness.dart';
import 'detail_opening.dart' show scrollTo;
import 'detail_support.dart';

DetailViewDto _series({
  List<SourceLinkDto>? sources,
  bool matching = false,
  String status = 'RELEASING',
}) => catalogView(
  head: detail(
    head: summary(format: 'TV', units: 12, status: status),
    nextAiring: NextAiringDto(episode: 6, airingAtSecs: BigInt.one),
  ),
  sources: sources,
  matching: matching,
);

Future<ScreenHarness> _open(WidgetTester tester, DetailViewDto view) async {
  final harness = ScreenHarness()..quickAnime = true;
  harness.catalog.storedDetail = view;
  harness.catalog.detailResult = view;
  harness.catalog.unitsResult = units(5);
  await harness.pump(
    tester,
    DetailScreen(
      request: DetailRequest(kind: MediaKindDto.anime, reference: ref(filmId)),
    ),
  );
  return harness;
}

Future<WatchRequest> _play(WidgetTester tester, ScreenHarness harness) async {
  await tester.tap(find.byKey(const Key('title-play')));
  await tester.pumpAndSettle();
  return harness.visits.single.extra! as WatchRequest;
}

void main() {
  test('only episodes that have aired are listed', () {
    final listed = quickUnitsOf(_series(), MediaKindDto.anime)!;
    expect(listed.units.map((unit) => unit.number), [1, 2, 3, 4, 5]);
    expect(quickUnitsOf(_series(), MediaKindDto.manga), isNull);
    expect(quickUnitsOf(siteView(), MediaKindDto.anime), isNull);
    final early = _series(status: 'NOT_YET_RELEASED');
    expect(quickUnitsOf(early, MediaKindDto.anime), isNull);
  });

  testWidgets('it can be watched while sources are still being matched', (
    tester,
  ) async {
    final view = _series(sources: const [], matching: true);
    final harness = await _open(tester, view);
    await scrollTo(tester, find.textContaining(quickLabel));
    expect(find.textContaining(quickLabel), findsOneWidget);
    final request = await _play(tester, harness);
    expect(request.preferredSource, isNull);
  });

  testWidgets('a source chosen by hand is respected', (tester) async {
    final view = _series(sources: [link('kura', manual: true)]);
    final harness = await _open(tester, view);
    final request = await _play(tester, harness);
    expect(request.preferredSource, 'kura');
  });
}
