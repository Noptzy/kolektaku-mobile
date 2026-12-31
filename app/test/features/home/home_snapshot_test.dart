import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/home/home_busy.dart';
import 'package:kolektaku/features/home/home_screen.dart';
import 'package:kolektaku/features/home/home_skeleton.dart';
import 'package:kolektaku/src/rust/dto/home.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/src/rust/error.dart';

import '../../support/fake_home_parts.dart';
import '../../support/screen_harness.dart';
import 'home_support.dart';

void storeAll(ScreenHarness harness, String prefix, {required bool fresh}) {
  for (final kind in [MediaKindDto.anime, MediaKindDto.manga]) {
    final whole = homeOf(kind == MediaKindDto.anime ? prefix : 'M');
    for (final part in HomePartDto.values) {
      harness.catalog.storedParts[(kind, part)] = partOfHome(
        whole,
        kind,
        part,
        fresh: fresh,
      );
    }
  }
}

void stillMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

bool _busy(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(HomeScreen)))
        .read(homeBusyProvider);

void main() {
  testWidgets('fresh stored parts show at once and are not fetched again', (
    tester,
  ) async {
    final harness = await openHome(
      tester,
      prepare: (harness) => storeAll(harness, 'Simpan', fresh: true),
    );
    expect(find.byType(HomeSkeleton), findsNothing);
    expect(find.text('Simpan top 1'), findsWidgets);
    final animeAsks = harness.catalog.partAsks.where(
      (ask) => ask.$1 == MediaKindDto.anime,
    );
    expect(animeAsks, isEmpty);
  });

  testWidgets(
    'stale stored parts show first, then the fresh answer replaces them',
    (tester) async {
      stillMotion(tester);
      final gate = Completer<void>();
      final harness = ScreenHarness();
      storeAll(harness, 'Lama', fresh: false);
      harness.catalog.onHome = (kind) async {
        await gate.future;
        return kind == MediaKindDto.anime ? homeOf('Baru') : homeOf('M');
      };
      await openHome(tester, prepare: (_) {}, harnessOverride: harness);
      expect(find.text('Lama top 1'), findsWidgets);
      expect(_busy(tester), isTrue);
      gate.complete();
      await tester.pumpAndSettle();
      expect(find.text('Baru top 1'), findsWidgets);
      expect(find.text('Lama top 1'), findsNothing);
      expect(_busy(tester), isFalse);
    },
  );

  testWidgets(
    'a failed refresh keeps the stored cards and says how old they are',
    (tester) async {
      await openHome(
        tester,
        prepare: (harness) {
          storeAll(harness, 'Lama', fresh: false);
          harness.catalog.homeError = BridgeError(
            kind: BridgeErrorKind.network,
            detail: 'offline',
          );
        },
      );
      expect(find.text('Lama top 1'), findsWidgets);
      expect(find.textContaining('Diperbarui'), findsOneWidget);
      expect(find.text('Coba lagi'), findsNothing);
    },
  );

  testWidgets(
    'without a stored latest part the quick site cards are asked first',
    (tester) async {
      final harness = await openHome(tester);
      expect(harness.catalog.quickLatestCalls, greaterThanOrEqualTo(2));
    },
  );

  testWidgets('a stored latest part skips the quick site cards', (
    tester,
  ) async {
    final harness = await openHome(
      tester,
      prepare: (harness) => storeAll(harness, 'Simpan', fresh: true),
    );
    expect(harness.catalog.quickLatestCalls, lessThanOrEqualTo(1));
  });

  testWidgets('pulling down keeps the old cards on screen while it refreshes', (
    tester,
  ) async {
    stillMotion(tester);
    final gate = Completer<void>();
    var calls = 0;
    final harness = await openHome(
      tester,
      prepare: (harness) => harness.catalog.onHome = (kind) async {
        calls++;
        if (calls > 9) await gate.future;
        return kind == MediaKindDto.anime ? homeOf('A') : homeOf('M');
      },
    );
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, 400),
      1000,
    );
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(HomeSkeleton), findsNothing);
    expect(find.text('A top 1'), findsWidgets);
    gate.complete();
    await tester.pumpAndSettle();
    expect(harness.catalog.partAsks.where((ask) => ask.$3), isNotEmpty);
  });
}
