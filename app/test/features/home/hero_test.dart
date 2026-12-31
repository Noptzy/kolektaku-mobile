import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/core/title_kind.dart';
import 'package:kolektaku/features/detail/page/title_tools.dart' show moreLabel;
import 'package:kolektaku/features/dev/gallery/sample_media.dart';
import 'package:kolektaku/features/home/hero/hero_item.dart';
import 'package:kolektaku/features/home/hero/hero_launch.dart';
import 'package:kolektaku/src/rust/dto/cards.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/watch/watch_request.dart';

import '../../support/fake_film_gateway.dart';
import '../../support/screen_shots.dart';
import 'home_support.dart';
import 'hero_scene.dart';

void main() {
  setUpAll(loadDesignFonts);

  group('words', () {
    test('the place comes from the most popular list, then the category', () {
      final home = homeOf('A');
      final items = heroItems(
        homes: {TitleKind.anime: home},
        focus: TitleKind.anime,
        started: const [],
      );
      expect(items.last.place, 'Nomor 1 di anime sedang ramai');
      expect(items.first.place, 'Rating tertinggi minggu ini');
      expect(items.length, lessThanOrEqualTo(heroCount));
    });

    test('the button says what will happen', () {
      expect(item(1).action, 'Mulai nonton');
      expect(item(1, kind: TitleKind.manga).action, 'Mulai baca');
      final started = HeroItem(
        kind: TitleKind.anime,
        card: sampleCard(77),
        place: '',
        progress: progress(MediaKindDto.anime, 'Judul'),
      );
      expect(started.action, 'Lanjut episode 3');
    });
  });

  group('launch', () {
    test('a new anime starts at its first episode', () {
      final launch = heroLaunch(item(1))!;
      expect(launch.route, Routes.watch);
      expect((launch.extra as WatchRequest).episode, 1);
    });

    test('a series starts at season one and a movie has no season', () {
      WatchRequest open(FilmRefDto film) {
        final card = filmCard(filmNamed('Film', film));
        final launch = heroLaunch(
          HeroItem(kind: TitleKind.film, card: card, place: ''),
        )!;
        expect(launch.route, Routes.filmWatch);
        return launch.extra as WatchRequest;
      }

      expect(open(breakingBad).film!.season, 1);
      expect(open(dune).film!.season, 0);
    });

    test('a book or a title not yet aired opens its own page', () {
      expect(heroLaunch(item(1, kind: TitleKind.manga)), isNull);
      final card = sampleCard(1);
      final later = MediaCardDto(
        reference: card.reference,
        title: card.title,
        status: 'NOT_YET_RELEASED',
        genres: const [],
        limited: false,
        sources: const [],
      );
      final waiting = HeroItem(kind: TitleKind.anime, card: later, place: '');
      expect(heroLaunch(waiting), isNull);
      expect(waiting.action, moreLabel);
    });
  });

  group('turning', () {
    testWidgets('moves on every interval and starts over at the end', (
      tester,
    ) async {
      await show(tester, autoPlay: every);
      expect(shown(1), findsOneWidget);
      await turn(tester);
      expect(shown(2), findsOneWidget);
      await turn(tester);
      await turn(tester);
      expect(shown(1), findsOneWidget);
    });

    testWidgets('a finger on the hero holds it still', (tester) async {
      await show(tester, autoPlay: every);
      final finger = await tester.startGesture(const Offset(200, 100));
      await tester.pump(const Duration(seconds: 10));
      expect(shown(1), findsOneWidget);
      await finger.up();
      await turn(tester);
      expect(shown(2), findsOneWidget);
    });

    testWidgets('a swipe over the words turns both ways', (tester) async {
      await show(tester);
      await tester.drag(shown(1), const Offset(-80, 0));
      await tester.pumpAndSettle();
      expect(shown(2), findsOneWidget);
      await tester.drag(shown(2), const Offset(80, 0));
      await tester.pumpAndSettle();
      expect(shown(1), findsOneWidget);
    });

    testWidgets('a dot or a cover jumps to its title', (tester) async {
      await show(tester);
      await tester.tap(find.bySemanticsLabel('Tampilkan Judul 3'));
      await tester.pumpAndSettle();
      expect(shown(3), findsOneWidget);
      await show(tester, size: const Size(1440, 900));
      await tester.tap(find.bySemanticsLabel('Tampilkan Judul 2'));
      await tester.pumpAndSettle();
      expect(shown(2), findsOneWidget);
    });

    testWidgets('a single title has no dots and never turns', (tester) async {
      await show(tester, count: 1, autoPlay: every);
      await tester.pump(const Duration(seconds: 9));
      expect(shown(1), findsOneWidget);
      expect(find.byKey(const Key('hero-dot-on')), findsNothing);
    });
  });
}
