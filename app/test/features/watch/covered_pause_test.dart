import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/page_cover.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'watch_harness.dart';

Route<void> page(Widget child) =>
    PageRouteBuilder(pageBuilder: (context, _, _) => child);

Future<NavigatorState> openOver(
  WidgetTester tester,
  WatchHarness harness,
) async {
  final navigator = GlobalKey<NavigatorState>();
  stillMotion(tester);
  await tester.pumpWidget(
    ShadApp(
      navigatorKey: navigator,
      navigatorObservers: [pageObserver],
      darkTheme: kolektakuDarkTheme(),
      themeMode: ThemeMode.dark,
      home: const SizedBox.expand(),
    ),
  );
  unawaited(navigator.currentState!.push(page(harness.page())));
  await tester.pumpAndSettle();
  return navigator.currentState!;
}

bool playing(WatchHarness harness) => harness.engine.snapshot.value.playing;

void main() {
  testWidgets('another page over the player pauses it until it returns', (
    tester,
  ) async {
    final harness = WatchHarness();
    final navigator = await openOver(tester, harness);
    expect(playing(harness), isTrue);

    unawaited(navigator.push(page(const SizedBox.expand())));
    await tester.pumpAndSettle();
    expect(playing(harness), isFalse);
    expect(harness.engine.disposed, isFalse);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(playing(harness), isTrue);
  });

  testWidgets('a video paused by hand stays paused after returning', (
    tester,
  ) async {
    final harness = WatchHarness();
    final navigator = await openOver(tester, harness);
    await harness.engine.pause();
    unawaited(navigator.push(page(const SizedBox.expand())));
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    expect(playing(harness), isFalse);
  });

  testWidgets('a video that finishes loading behind a page stays quiet', (
    tester,
  ) async {
    final hold = Completer<void>();
    final harness = WatchHarness(hold: hold);
    final navigator = await openOver(tester, harness);
    unawaited(navigator.push(page(const SizedBox.expand())));
    await tester.pumpAndSettle();
    hold.complete();
    await tester.pumpAndSettle();
    expect(harness.engine.log, contains('open'));
    expect(playing(harness), isFalse);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(playing(harness), isTrue);
  });

  testWidgets('leaving the player ends the video', (tester) async {
    final harness = WatchHarness();
    final navigator = await openOver(tester, harness);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(harness.engine.disposed, isTrue);
  });
}
