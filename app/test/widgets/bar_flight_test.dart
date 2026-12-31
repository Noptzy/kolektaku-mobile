import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/detail/page/phone_title_tools.dart';
import 'package:kolektaku/features/detail/page/title_tools.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/widgets/bar_flight.dart';
import 'package:kolektaku/widgets/floating_dock.dart';

import '../features/detail/detail_support.dart';
import '../support/app_shots.dart';
import '../support/screen_harness.dart';

const _phone = Size(390, 844);

ScreenHarness _harness(Completer<void> gate) => ScreenHarness()
  ..catalog.detailResult = catalogView()
  ..catalog.unitsResult = units(12)
  ..catalog.detailGate = gate.future;

GoRouter _router(WidgetTester tester) =>
    GoRouter.of(tester.element(find.byType(FloatingDock).first));

void _openTitle(GoRouter router) => unawaited(
  router.push<void>(
    Routes.detail,
    extra: DetailRequest(kind: MediaKindDto.anime, reference: ref(filmId)),
  ),
);

Future<void> _frames(WidgetTester tester, int count) async {
  for (var frame = 0; frame < count; frame++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  testWidgets('the navbar turns into the bar of the title and back', (
    tester,
  ) async {
    final gate = Completer<void>();
    await openWholeApp(
      tester,
      at: Routes.schedule,
      size: _phone,
      harness: _harness(gate),
    );
    final dock = tester.getRect(find.byType(FloatingDock));
    final router = _router(tester);
    _openTitle(router);
    await _frames(tester, 6);
    expect(find.byType(BarFlight), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _frames(tester, 60);
    expect(find.byType(BarFlight), findsNothing);
    final bar = find.byType(PhoneTitleTools);
    expect(bar, findsOneWidget);
    expect(
      find.descendant(of: bar, matching: find.text(waitingLabel)),
      findsOneWidget,
    );
    final waiting = tester.element(bar);
    gate.complete();
    await _frames(tester, 60);
    expect(tester.element(bar), same(waiting));
    expect(find.text(waitingLabel), findsNothing);
    router.pop();
    await _frames(tester, 6);
    expect(find.byType(BarFlight), findsOneWidget);
    await _frames(tester, 60);
    expect(find.byType(BarFlight), findsNothing);
    expect(bar, findsNothing);
    expect(tester.getRect(find.byType(FloatingDock)), dock);
    expect(tester.takeException(), isNull);
  });

  testWidgets('leaving for another tab brings the navbar back', (tester) async {
    await openWholeApp(
      tester,
      at: Routes.schedule,
      size: _phone,
      harness: _harness(Completer<void>()..complete()),
    );
    final router = _router(tester);
    _openTitle(router);
    await _frames(tester, 70);
    router.go(Routes.collection);
    await _frames(tester, 90);
    final dock = tester.widget<FloatingDock>(find.byType(FloatingDock));
    expect(dock.destinations[dock.currentIndex].label, 'Koleksi');
    expect(find.byType(BarFlight), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('reduced motion swaps the bars without a flight', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await openWholeApp(
      tester,
      at: Routes.schedule,
      size: _phone,
      harness: _harness(Completer<void>()..complete()),
    );
    _openTitle(_router(tester));
    await _frames(tester, 4);
    expect(find.byType(BarFlight), findsNothing);
    await _frames(tester, 60);
    expect(find.byType(PhoneTitleTools), findsOneWidget);
  });
}
