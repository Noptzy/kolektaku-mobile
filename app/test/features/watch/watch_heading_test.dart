import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/watch/watch_heading.dart';
import 'package:kolektaku/features/watch/watch_labels.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/features/watch/watch_shelf.dart';
import 'package:kolektaku/src/rust/dto/art.dart';
import 'package:kolektaku/src/rust/dto/episodes.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_harness.dart';
import 'watch_fixtures.dart';

const _logo = TitleLogoDto(url: 'https://img.test/logo.png', ratio: 3);

final _infos = {
  12.0: const EpisodeInfoDto(
    number: 12,
    title: 'Luka',
    overview: 'Trost harus direbut.',
    minutes: 24,
    score: 5.62,
  ),
};

WatchRequest request({String? synopsis}) => WatchRequest(
  reference: reference,
  kind: MediaKindDto.anime,
  title: 'Shingeki no Kyojin',
  episode: 12,
  synopsis: synopsis,
);

WatchRequest _film(FilmRefDto film, {int season = 0, int episode = 0}) =>
    filmWatchRequest(
      FilmTargetDto(reference: film, season: season, episode: episode),
      title: 'Judul film',
    );

WatchWords _words({
  WatchRequest? asked,
  EpisodeInfosMap infos = const {},
  int count = 25,
  WatchShelf shelf = const WatchShelf(),
}) => watchWords(
  request: asked ?? request(synopsis: 'Cerita judul.'),
  infos: infos,
  current: 12,
  count: count,
  shelf: shelf,
);

typedef EpisodeInfosMap = Map<double, EpisodeInfoDto>;

void main() {
  group('what the heading says', () {
    test('an episode with a name says its number in the facts', () {
      final words = _words(infos: _infos);
      expect(words.name, 'Luka');
      expect(words.facts, 'Episode 12 · 24 menit · skor 5.6');
      expect(words.story, 'Trost harus direbut.');
    });

    test('with a logo the title moves into the facts', () {
      final words = _words(
        infos: _infos,
        shelf: const WatchShelf(logo: _logo),
      );
      expect(words.facts, startsWith('Shingeki no Kyojin · Episode 12'));
    });

    test('an episode without a name is called by its number once', () {
      final words = _words();
      expect(words.name, 'Episode 12');
      expect(words.facts, isEmpty);
      expect(words.story, 'Cerita judul.');
    });

    test('a movie says its year and length instead of an episode', () {
      final words = _words(
        asked: _film(dune),
        shelf: const WatchShelf(year: 2024, minutes: 167),
      );
      expect(words.name, isNull);
      expect(words.facts, '2024 · 167 menit');
    });

    test('a series says its season', () {
      final series = _film(breakingBad, season: 2, episode: 3);
      expect(unitName(series, 3), 'Musim 2 · Episode 3');
      expect(unitName(_film(dune), 1), isEmpty);
    });
  });

  group('the line on the player', () {
    test('names the episode after its number', () {
      expect(playerLine(request(), _infos, 12), 'Episode 12 · Luka');
      expect(playerLine(request(), const {}, 12), 'Episode 12');
    });

    test('is the year for a movie', () {
      expect(playerLine(_film(dune), const {}, 1, year: 2024), '2024');
      expect(playerLine(_film(dune), const {}, 1), isEmpty);
    });
  });

  group('WatchHeading', () {
    Future<void> show(
      WidgetTester tester,
      WatchWords words, {
      VoidCallback? onDetail,
    }) => ScreenHarness().pump(
      tester,
      Align(
        alignment: Alignment.topCenter,
        child: WatchHeading(words: words, onDetail: onDetail),
      ),
    );

    testWidgets('puts the facts under the episode name', (tester) async {
      await show(tester, _words(infos: _infos));
      final name = tester.getRect(find.byKey(const Key('watch-name')));
      final facts = tester.getRect(find.byKey(const Key('watch-facts')));
      expect(facts.top, greaterThanOrEqualTo(name.bottom));
      expect(find.byKey(const Key('title-story')), findsOneWidget);
    });

    testWidgets('has no story when there is none', (tester) async {
      await show(tester, _words(asked: request()));
      expect(find.byKey(const Key('title-story')), findsNothing);
    });

    testWidgets('the title opens the detail page', (tester) async {
      var opened = 0;
      await show(tester, _words(infos: _infos), onDetail: () => opened++);
      await tester.tap(find.byKey(const Key('watch-detail')));
      await tester.pumpAndSettle();
      expect(opened, 1);
    });
  });
}
