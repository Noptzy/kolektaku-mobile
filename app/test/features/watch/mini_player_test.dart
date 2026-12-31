import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kolektaku/core/page_cover.dart';
import 'package:kolektaku/core/theme/kolektaku_theme.dart';
import 'package:kolektaku/features/watch/mini/mini_player_host.dart';
import 'package:kolektaku/features/watch/player/engine_view.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/features/watch/watch_screen.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../support/fake_download_gateway.dart';
import 'watch_harness.dart';

final _open = find.byKey(const Key('mini-open'));
final _close = find.byKey(const Key('mini-close'));

class _Stage {
  _Stage(this.harness, [this.other]);

  final WatchHarness harness;
  final WatchHarness? other;
  WatchRequest? reopened;
  late final GoRouter router = GoRouter(
    observers: [pageObserver],
    routes: [
      GoRoute(path: '/', builder: (_, _) => const SizedBox.expand()),
      GoRoute(path: '/atas', builder: (_, _) => const SizedBox.expand()),
      GoRoute(
        path: '/watch',
        builder: (_, state) {
          final again = state.extra as WatchRequest?;
          reopened = again;
          return again == null ? harness.screen() : harness.screen(again);
        },
      ),
      GoRoute(path: '/lain', builder: (_, _) => other!.screen()),
    ],
  );

  bool get playing => harness.engine.snapshot.value.playing;

  Future<void> show(WidgetTester tester) async {
    stillMotion(tester);
    await tester.pumpWidget(
      withDownloadFakes(
        ShadApp.router(
          darkTheme: kolektakuDarkTheme(),
          themeMode: ThemeMode.dark,
          routerConfig: router,
          builder: (context, child) => MiniPlayerHost(
            router: router,
            pip: harness.pip,
            awake: harness.awake,
            child: child!,
          ),
        ),
        harness.downloads,
      ),
    );
    await go(tester, '/watch');
  }

  Future<void> go(WidgetTester tester, String place) async {
    unawaited(router.push(place));
    await tester.pumpAndSettle();
  }

  Future<void> back(WidgetTester tester) async {
    router.pop();
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('leaving a playing video keeps it on in a small window', (
    tester,
  ) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    expect(_open, findsNothing);
    await stage.back(tester);
    expect(_open, findsOneWidget);
    expect(find.byType(EngineView), findsOneWidget);
    expect(stage.playing, isTrue);
    expect(stage.harness.engine.disposed, isFalse);
    expect(stage.harness.awake.on, isTrue);

    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(_open, findsNothing);
    expect(stage.harness.engine.disposed, isTrue);
    expect(stage.harness.awake.on, isFalse);
  });

  testWidgets('the small window opens the same video again', (tester) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    await stage.back(tester);
    await tester.tapAt(tester.getTopLeft(_open) + const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(stage.reopened, isNotNull);
    expect(_open, findsNothing);
    expect(find.byType(WatchScreen), findsOneWidget);
    expect(find.byType(EngineView), findsOneWidget);
    expect(stage.harness.loads, 1);
    expect(stage.playing, isTrue);
  });

  testWidgets('a page over the player shrinks it until the way back', (
    tester,
  ) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    await stage.go(tester, '/atas');
    expect(_open, findsOneWidget);
    expect(stage.playing, isTrue);
    await tester.tapAt(tester.getTopLeft(_open) + const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(_open, findsNothing);
    expect(find.byType(WatchScreen), findsOneWidget);
    expect(stage.playing, isTrue);
    expect(stage.harness.engine.disposed, isFalse);
  });

  testWidgets('closing it over the player leaves the video paused', (
    tester,
  ) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    await stage.go(tester, '/atas');
    await tester.tap(_close);
    await tester.pumpAndSettle();
    expect(stage.playing, isFalse);
    await stage.back(tester);
    expect(stage.harness.engine.disposed, isFalse);
    expect(stage.playing, isFalse);
  });

  testWidgets('a paused video ends when its page is left', (tester) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    await stage.harness.engine.pause();
    await stage.back(tester);
    expect(_open, findsNothing);
    expect(stage.harness.engine.disposed, isTrue);
  });

  testWidgets('another video silences the first one', (tester) async {
    final other = WatchHarness();
    final stage = _Stage(WatchHarness(), other);
    await stage.show(tester);
    await stage.back(tester);
    await stage.go(tester, '/lain');
    expect(_open, findsNothing);
    expect(stage.harness.engine.disposed, isTrue);
    expect(other.engine.snapshot.value.playing, isTrue);
  });

  testWidgets('a video opened over another one plays alone', (tester) async {
    final other = WatchHarness();
    final stage = _Stage(WatchHarness(), other);
    await stage.show(tester);
    await stage.go(tester, '/lain');
    expect(stage.playing, isFalse);
    expect(other.engine.snapshot.value.playing, isTrue);
    await stage.back(tester);
    expect(stage.playing, isFalse);
    expect(other.engine.snapshot.value.playing, isTrue);
    expect(_open, findsOneWidget);
  });

  testWidgets('it can be dragged to another corner', (tester) async {
    final stage = _Stage(WatchHarness());
    await stage.show(tester);
    await stage.back(tester);
    final before = tester.getCenter(_open);
    await tester.drag(_open, const Offset(-600, -400));
    await tester.pumpAndSettle();
    final after = tester.getCenter(_open);
    expect(after.dx, lessThan(before.dx));
    expect(after.dy, lessThan(before.dy));
  });
}
