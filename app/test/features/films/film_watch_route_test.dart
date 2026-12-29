import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/films/film_watch_route.dart';
import 'package:kolektaku/features/films/home_films.dart';
import 'package:kolektaku/features/home/home_first_paint.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/watch/player/own_controls_view.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import '../watch/fake_engine.dart';

class _OwnEngine extends FakeEngine implements OwnControlsEngine {
  final StreamController<void> asks = StreamController.broadcast();

  @override
  Stream<void> get fullscreenAsks => asks.stream;
}

class _Painted extends HomeFirstPaint {
  @override
  bool build() => true;
}

void _answerChannels(WidgetTester tester) {
  for (final name in const [
    'app.kolektaku.mobile/pip',
    'app.kolektaku.mobile/awake',
  ]) {
    final channel = MethodChannel(name);
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
}

void main() {
  testWidgets(
    'a film keeps the controls of its source and nothing of ours on top',
    (tester) async {
      final harness = ScreenHarness();
      final engine = _OwnEngine();
      _answerChannels(tester);
      await harness.pump(
        tester,
        FilmWatchRoute(
          request: WatchRequest(
            reference: filmReference(dune),
            kind: MediaKindDto.anime,
            title: 'Dune: Part Two',
            episode: 1,
            film: (reference: dune, season: 0),
          ),
        ),
        extra: [filmEngineProvider.overrideWithValue((_) => engine)],
        settle: false,
      );
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(harness.films.opened.single.reference, dune);
      expect(engine.opened.single.url, startsWith('film:'));
      expect(find.byKey(const Key('fake-video')), findsOneWidget);
      expect(find.byType(OwnControlsView), findsOneWidget);
      expect(find.byKey(const Key('controls-fade')), findsNothing);
      expect(find.byKey(const Key('zone-forward')), findsNothing);
      expect(find.byKey(const Key('back')), findsOneWidget);
      expect(find.byKey(const Key('player-settings')), findsOneWidget);
      expect(find.byKey(const Key('change-server')), findsNothing);
      expect(find.textContaining('Ep 1'), findsNothing);
      engine.asks.add(null);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('back')), findsNothing);
      expect(find.byKey(const Key('fake-video')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
    },
  );

  testWidgets('home offers a way in without a list', (tester) async {
    final harness = ScreenHarness();
    final painted = homeFirstPaintProvider.overrideWith(_Painted.new);
    await harness.pump(tester, const HomeFilms(), extra: [painted]);
    await tester.tap(find.text('Jelajahi film & series'));
    await tester.pumpAndSettle();
    expect(harness.visits.single.path, Routes.films);
  });

  testWidgets('home shows the films that are trending', (tester) async {
    final painted = homeFirstPaintProvider.overrideWith(_Painted.new);
    final full = ScreenHarness();
    full.films.cards = [filmNamed('Dune: Part Two', dune)];
    await full.pump(tester, const HomeFilms(), extra: [painted]);
    await tester.tap(find.text('Dune: Part Two'));
    await tester.pumpAndSettle();
    expect(full.visits.single.extra, dune);
  });
}
