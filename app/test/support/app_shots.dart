import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/app_scope.dart';
import 'package:kolektaku/core/router.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/features/detail/page/title_page.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'screen_harness.dart';

Future<void> openWholeApp(
  WidgetTester tester, {
  required String at,
  required Size size,
  ScreenHarness? harness,
  List<Override> extra = const [],
  ({String path, Object extra})? then,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final whole = harness ?? ScreenHarness();
  final router = createRouter(initialLocation: at);
  await tester.pumpWidget(
    kolektakuScope(
      overrides: [...whole.overrides, ...extra],
      child: ShadApp.router(
        debugShowCheckedModeBanner: false,
        darkTheme: kolektakuDarkTheme(),
        themeMode: ThemeMode.dark,
        routerConfig: router,
      ),
    ),
  );
  await tester.pump();
  if (then != null) unawaited(router.push<void>(then.path, extra: then.extra));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 900));
}

Future<void> scrollShot(WidgetTester tester, double by) async {
  final page = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((one) => one.position.axis == Axis.vertical);
  final position = page.first.position;
  position.jumpTo((position.pixels + by).clamp(0.0, position.maxScrollExtent));
  await tester.pump();
}

Future<bool> scrollDetail(
  WidgetTester tester,
  double by, {
  Type screen = TitlePage,
}) async {
  final page = find.byType(screen);
  final view = tester
      .stateList<ScrollableState>(
        find.descendant(of: page, matching: find.byType(Scrollable)),
      )
      .firstWhere((one) => one.position.axis == Axis.vertical);
  final position = view.position;
  final before = position.pixels;
  position.jumpTo((before + by).clamp(0.0, position.maxScrollExtent));
  await tester.pump();
  return position.pixels > before;
}
