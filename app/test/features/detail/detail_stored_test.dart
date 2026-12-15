import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/detail_skeleton.dart';
import 'package:kolektaku/src/rust/error.dart';

import 'detail_screen_basics_test.dart' show open;
import 'detail_support.dart';

void main() {
  testWidgets('a stored detail shows at once while the fresh one is fetched', (
    tester,
  ) async {
    final gate = Completer<void>();
    await open(
      tester,
      prepare: (harness) {
        harness.catalog.storedDetail = catalogView();
        harness.catalog.detailGate = gate.future;
      },
    );
    expect(find.byType(DetailSkeleton), findsNothing);
    expect(find.text('Kimi no Na wa.'), findsWidgets);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('Kimi no Na wa.'), findsWidgets);
  });

  testWidgets('a failing refresh keeps the stored detail instead of an error', (
    tester,
  ) async {
    await open(
      tester,
      prepare: (harness) {
        harness.catalog.storedDetail = catalogView();
        harness.catalog.detailError = BridgeError(
          kind: BridgeErrorKind.network,
          detail: 'offline',
        );
      },
    );
    expect(find.text('Kimi no Na wa.'), findsWidgets);
    expect(find.text('Coba lagi'), findsNothing);
  });

  testWidgets(
    'stored episodes show while new ones are checked, then the new list wins',
    (tester) async {
      final gate = Completer<void>();
      final opened = await open(
        tester,
        unitCount: 10,
        prepare: (harness) {
          harness.catalog.storedUnits = units(9);
          harness.catalog.unitsGate = gate.future;
        },
      );
      expect(find.byKey(const Key('units-checking')), findsOneWidget);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('units-checking')), findsNothing);
      expect(opened.harness.catalog.unitSources, isNotEmpty);
    },
  );

  testWidgets(
    'without a stored list the episodes wait for the source as before',
    (tester) async {
      await open(tester);
      expect(find.byKey(const Key('units-checking')), findsNothing);
    },
  );
}
