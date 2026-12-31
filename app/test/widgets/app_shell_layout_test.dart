import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kolektaku/core/router.dart';
import 'package:kolektaku/core/theme/glass_tokens.dart';
import 'package:kolektaku/widgets/dock_inset.dart';
import 'package:kolektaku/widgets/floating_dock.dart';
import 'package:kolektaku/widgets/side_rail.dart';
import 'package:kolektaku/features/settings/hub/hub_phone.dart';
import 'package:kolektaku/features/settings/hub/hub_rows.dart';

import 'dock_support.dart';
import 'widget_harness.dart';
import 'app_shell_scene.dart';

void main() {
  testWidgets('the dock floats with side margins above the bottom edge', (
    tester,
  ) async {
    await open(tester);
    final dock = tester.getRect(find.byType(FloatingDock));
    expect(dock.height, DockMetrics.height);
    expect(dock.left, DockMetrics.sideInset);
    expect(phoneLarge.width - dock.right, DockMetrics.sideInset);
    expect(phoneLarge.height - dock.bottom, DockMetrics.gapAboveSystem);
  });

  testWidgets('the last settings group can be scrolled clear of the dock', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(bar('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(HubPhone), const Offset(0, -3000));
    await tester.pumpAndSettle();
    final dockTop = tester.getTopLeft(find.byType(FloatingDock)).dy;
    final lastBottom = tester.getRect(find.byType(ReleaseRow)).bottom;
    expect(lastBottom, lessThanOrEqualTo(dockTop));
  });

  testWidgets('the home screen reserves room for the dock at its end', (
    tester,
  ) async {
    await open(tester);
    expect(
      tester.getSize(find.byType(DockSpace).first).height,
      DockMetrics.clearance(0),
    );
  });

  testWidgets('the watch screen route is outside the shell', (tester) async {
    final router = createRouter();
    expect(
      router.configuration.routes.whereType<GoRoute>().any(
        (route) => route.path == '/watch',
      ),
      isTrue,
    );
  });

  const desktop = Size(1440, 900);

  testWidgets('a wide window has the rail, a phone or a flat one the dock', (
    tester,
  ) async {
    await open(tester, size: desktop);
    expect(find.byType(FloatingDock), findsNothing);
    expect(
      tester.getRect(find.byType(SideRail)),
      const Rect.fromLTWH(23, 306, 64, 288),
    );
    await open(tester, size: const Size(1440, 400));
    expect(find.byType(SideRail), findsNothing);
    final dock = tester.getRect(find.byType(FloatingDock));
    expect(dock.width, DockMetrics.maxWidth);
    expect(dock.center.dx, 720);
  });

  testWidgets('the rail switches screens and leaves 72 at the end', (
    tester,
  ) async {
    await open(tester, size: desktop);
    expect(tester.getSize(find.byType(DockSpace).first).height, 72);
    await tester.tap(menu('Koleksi'));
    await tester.pumpAndSettle();
    expect(tester.widget<SideRail>(find.byType(SideRail)).currentIndex, 3);
  });

  testWidgets('resizing the window keeps what was typed in search', (
    tester,
  ) async {
    await open(tester, at: '/cari');
    await tester.enterText(find.byType(EditableText).first, 'frieren');
    tester.view.physicalSize = desktop;
    await tester.pump();
    expect(find.byType(SideRail), findsOneWidget);
    expect(find.text('frieren'), findsOneWidget);
    tester.view.physicalSize = phoneLarge;
    await tester.pumpAndSettle();
    expect(find.text('frieren'), findsOneWidget);
  });
}
