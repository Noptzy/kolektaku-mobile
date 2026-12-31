import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/detail_screen.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/src/rust/error.dart';

import '../features/detail/detail_support.dart';
import 'audit_harness.dart';
import 'screens_audit_scene.dart';

void main() {
  testWidgets('detail of an anime with a very long title and source', (
    tester,
  ) async {
    await auditScreen(
      tester,
      name: 'detail anime',
      screen: () => DetailScreen(request: request(MediaKindDto.anime)),
      prepare: (harness) {
        harness.catalog.detailResult = catalogView(
          head: detail(
            head: summary(title: long, english: long),
          ),
          sources: [
            link('a', name: 'Sumber anime 1'),
            link('b', name: 'Sumber anime 2'),
          ],
        );
        harness.catalog.unitsResult = units(12);
      },
    );
  });

  testWidgets('detail of an anime whose match is doubtful', (tester) async {
    await auditScreen(
      tester,
      name: 'detail ragu',
      screen: () => DetailScreen(request: request(MediaKindDto.anime)),
      prepare: (harness) {
        final doubtful = SourceLinkDto(
          source: 'a',
          sourceName: 'Sumber anime 1',
          item: 'item-a',
          confidence: 0.7,
          manual: false,
          needsHint: true,
          matchedTitle: long,
          variants: const [],
        );
        harness.catalog.detailResult = catalogView(sources: [doubtful]);
        harness.catalog.unitsResult = units(12, source: 'a');
      },
    );
  });

  testWidgets('detail of a novel nobody has shows its empty state whole', (
    tester,
  ) async {
    await auditScreen(
      tester,
      name: 'detail novel kosong',
      screen: () => DetailScreen(request: request(MediaKindDto.novel)),
      prepare: (harness) {
        harness.catalog.detailResult = catalogView(
          head: detail(
            head: summary(kind: MediaKindDto.novel, title: long),
          ),
        );
        harness.catalog.unitsResult = units(0);
      },
      after: (tester) async {
        await tester.scrollUntilVisible(
          find.text('Bukan ini?'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Bukan ini?'), findsWidgets);
      },
    );
  });

  testWidgets('detail of a title that has not aired yet', (tester) async {
    await auditScreen(
      tester,
      name: 'detail belum tayang',
      screen: () => DetailScreen(request: request(MediaKindDto.anime)),
      prepare: (harness) {
        harness.catalog.detailResult = catalogView(
          head: detail(head: summary(status: 'NOT_YET_RELEASED')),
        );
        harness.catalog.unitsResult = units(0);
      },
    );
  });

  testWidgets('detail when the list fails to load', (tester) async {
    await auditScreen(
      tester,
      name: 'detail gagal',
      screen: () => DetailScreen(request: request(MediaKindDto.manga)),
      prepare: (harness) {
        harness.catalog.detailResult = catalogView(
          head: detail(head: summary(kind: MediaKindDto.manga)),
        );
        harness.catalog.unitsError = const BridgeError(
          kind: BridgeErrorKind.notFound,
          detail: 'x',
        );
      },
    );
  });
}
