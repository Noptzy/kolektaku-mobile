import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/detail/episode_section.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/films/film_watch_route.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import '../watch/fake_engine.dart';

const _tick = Duration(milliseconds: 100);

Future<void> _wait(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump(_tick);
  }
}

Future<void> _tapShown(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await _wait(tester);
  await tester.tap(finder);
  await _wait(tester);
}

Future<ScreenHarness> _open(WidgetTester tester) async {
  for (final name in const ['pip', 'awake']) {
    final channel = MethodChannel('app.kolektaku.mobile/$name');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }
  final harness = ScreenHarness();
  harness.films
    ..seasons = const [
      FilmSeasonDto(number: 4, name: 'Season 4', episodeCount: 2),
      FilmSeasonDto(number: 5, name: 'Season 5', episodeCount: 2),
    ]
    ..episodeList = const [
      FilmEpisodeDto(
        number: 1,
        title: 'Satu',
        thumbnailUrl: 'https://img.test/1.jpg',
        score: 8.8,
        minutes: 47,
      ),
      FilmEpisodeDto(
        number: 2,
        title: 'Dua',
        thumbnailUrl: 'https://img.test/2.jpg',
        score: 9.2,
        minutes: 47,
      ),
    ];
  await harness.pump(
    tester,
    FilmWatchRoute(
      request: filmWatchRequest(
        const FilmTargetDto(reference: breakingBad, season: 5, episode: 1),
        title: 'Breaking Bad',
      ),
    ),
    extra: [filmEngineProvider.overrideWithValue((_) => FakeEngine())],
    size: const Size(390, 1600),
    settle: false,
  );
  await _wait(tester);
  return harness;
}

Future<void> _close(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('the watch page lists episodes like the detail page', (
    tester,
  ) async {
    await _open(tester);
    expect(find.byType(EpisodeSection), findsOneWidget);
    for (final score in ['8.8', '9.2']) {
      expect(find.text(score), findsWidgets);
    }
    expect(find.text('Sedang diputar'), findsOneWidget);
    expect(find.text('Musim 5'), findsOneWidget);
    await _close(tester);
  });

  testWidgets('another season can be browsed and played from there', (
    tester,
  ) async {
    final harness = await _open(tester);
    await _tapShown(tester, find.byKey(const Key('season-4')));
    expect(harness.films.opened, hasLength(1));
    expect(find.text('Sedang diputar'), findsNothing);
    await _tapShown(tester, find.text('Dua').last);
    expect(
      harness.films.opened.last,
      const FilmTargetDto(reference: breakingBad, season: 4, episode: 2),
    );
    expect(find.byKey(const Key('season-4')), findsOneWidget);
    expect(find.text('Sedang diputar'), findsOneWidget);
    await _close(tester);
  });
}
