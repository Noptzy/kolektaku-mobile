import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/page/title_tools.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/detail/detail_screen.dart';
import 'package:kolektaku/src/rust/dto/credits.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/screen_harness.dart';
import 'detail_support.dart';

const _button = Key('title-play');

Future<void> _open(WidgetTester tester, {DetailViewDto? view}) {
  final harness = ScreenHarness()
    ..catalog.detailResult = view ?? catalogView()
    ..catalog.unitsResult = units(0);
  return harness.pump(
    tester,
    DetailScreen(
      request: DetailRequest(kind: MediaKindDto.anime, reference: ref(filmId)),
    ),
  );
}

double _scrolled(WidgetTester tester) => tester
    .stateList<ScrollableState>(find.byType(Scrollable))
    .firstWhere((one) => one.position.axis == Axis.vertical)
    .position
    .pixels;

void main() {
  testWidgets('without a video the button goes down the page', (tester) async {
    await _open(tester);
    expect(
      find.descendant(of: find.byKey(_button), matching: find.text(moreLabel)),
      findsOneWidget,
    );
    expect(_scrolled(tester), 0);
    await tester.tap(find.byKey(_button));
    await tester.pumpAndSettle();
    expect(_scrolled(tester), greaterThan(100));
  });

  testWidgets('a trailer comes before the rest of the page', (tester) async {
    await _open(
      tester,
      view: catalogView(
        head: detail(
          trailer: const TrailerDto(site: 'youtube', videoId: 'xU47nhruN-Q'),
        ),
      ),
    );
    expect(
      find.descendant(
        of: find.byKey(_button),
        matching: find.text(trailerLabel),
      ),
      findsOneWidget,
    );
  });
}
