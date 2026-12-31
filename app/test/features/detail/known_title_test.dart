import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/detail/detail_screen.dart';
import 'package:kolektaku/features/detail/page/phone_title_tools.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/widgets/busy_ring.dart';

import '../../support/screen_harness.dart';
import 'detail_support.dart';

final _fromSite = MediaRefDto(
  kind: MediaRefKind.source,
  id: BigInt.zero,
  source: 'kura',
  item: 'x',
);

Future<ScreenHarness> _open(
  WidgetTester tester, {
  required MediaRefDto reference,
  required DetailViewDto view,
  void Function(ScreenHarness harness)? prepare,
}) async {
  final harness = ScreenHarness();
  harness.catalog.detailResult = view;
  harness.catalog.unitsResult = units(12);
  prepare?.call(harness);
  await harness.pump(
    tester,
    DetailScreen(
      request: DetailRequest(kind: MediaKindDto.anime, reference: reference),
    ),
  );
  return harness;
}

bool _busy(WidgetTester tester) => tester
    .widgetList<BusyRing>(
      find.descendant(
        of: find.byType(PhoneTitleTools),
        matching: find.byType(BusyRing),
      ),
    )
    .any((ring) => ring.busy);

void main() {
  testWidgets('a site title the catalog knows opens as the whole page', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      reference: _fromSite,
      view: catalogView(head: detail(episodes: told(12))),
    );
    expect(harness.catalog.detailAsks, [_fromSite, ref(filmId)]);
    expect(harness.catalog.chainAsks, [BigInt.from(filmId)]);
    expect(find.text('Kimi no Na wa.'), findsWidgets);
  });

  testWidgets('a site title nobody knows keeps its own page', (tester) async {
    final harness = await _open(tester, reference: _fromSite, view: siteView());
    expect(harness.catalog.detailAsks, [_fromSite]);
    expect(find.text('Judul Situs'), findsWidgets);
  });

  testWidgets('the bar shows the running line until everything is in', (
    tester,
  ) async {
    final gate = Completer<void>();
    await _open(
      tester,
      reference: ref(filmId),
      view: catalogView(head: detail(episodes: told(12))),
      prepare: (harness) => harness.catalog.chainGate = gate,
    );
    expect(_busy(tester), isTrue);
    gate.complete();
    await tester.pumpAndSettle();
    expect(_busy(tester), isFalse);
  });

  testWidgets('the seasons are asked with the title of the page', (
    tester,
  ) async {
    final harness = await _open(
      tester,
      reference: ref(filmId),
      view: catalogView(),
    );
    expect(harness.catalog.chainTitles, ['Kimi no Na wa.']);
  });
}
