import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kolektaku/core/destinations.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/widgets/side_rail.dart';
import 'package:kolektaku/widgets/wide_frame.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'dock_support.dart';
import 'widget_harness.dart';

const _desktop = Size(1440, 900);
final _inner = GlobalKey();

GoRouter _router({bool bleeds = false}) => GoRouter(
  initialLocation: '/koleksiku',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => shell,
      branches: [
        for (final one in appDestinations)
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: one.path,
                builder: (context, state) => Text('layar ${one.label}'),
              ),
            ],
          ),
      ],
    ),
    GoRoute(
      path: '/dalam',
      builder: (context, state) => WideFrame(
        bleeds: bleeds,
        child: SizedBox.expand(key: _inner, child: const Text('isi')),
      ),
    ),
  ],
);

Future<GoRouter> _open(
  WidgetTester tester, {
  Size size = _desktop,
  bool bleeds = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final router = _router(bleeds: bleeds);
  await tester.pumpWidget(
    ProviderScope(
      child: ShadApp.router(
        darkTheme: kolektakuDarkTheme(),
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  router.push('/dalam');
  await tester.pumpAndSettle();
  return router;
}

void main() {
  testWidgets('a phone shows only the page', (tester) async {
    await _open(tester, size: phoneLarge);
    expect(find.byType(SideRail), findsNothing);
    expect(tester.getSize(find.byKey(_inner)), phoneLarge);
  });

  testWidgets('a wide window keeps the rail with its own menu lit', (
    tester,
  ) async {
    await _open(tester);
    expect(tester.widget<SideRail>(find.byType(SideRail)).currentIndex, 3);
    expect(tester.getTopLeft(find.byKey(_inner)).dx, railRoom);
  });

  testWidgets('a bleeding page runs under the rail', (tester) async {
    await _open(tester, bleeds: true);
    expect(tester.getTopLeft(find.byKey(_inner)).dx, 0);
  });

  testWidgets('a menu closes the page and opens that menu', (tester) async {
    final router = await _open(tester);
    await tester.tap(menu('Jadwal'));
    await tester.pumpAndSettle();
    expect(find.text('isi'), findsNothing);
    expect(find.text('layar Jadwal'), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets('the page can hide the rail and give it a color', (tester) async {
    await _open(tester);
    final control = FrameScope.of(_inner.currentContext!)!;
    final before = ShadTheme.of(tester.element(find.byType(SideRail)))
        .colorScheme
        .primary;
    control.hue.value = 200;
    await tester.pumpAndSettle();
    expect(
      ShadTheme.of(tester.element(find.byType(SideRail))).colorScheme.primary,
      isNot(before),
    );
    control.railHidden.value = true;
    await tester.pump();
    expect(find.byType(SideRail), findsNothing);
  });

  testWidgets('resizing keeps the page alive', (tester) async {
    await _open(tester);
    final before = _inner.currentContext;
    tester.view.physicalSize = phoneLarge;
    await tester.pumpAndSettle();
    expect(_inner.currentContext, same(before));
  });
}
