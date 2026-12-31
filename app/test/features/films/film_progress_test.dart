import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/collection/history_launch.dart';
import 'package:kolektaku/features/films/film_loader.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/films/film_turns.dart';
import 'package:kolektaku/features/home/resume_card.dart';
import 'package:kolektaku/features/watch/player/retry_plan.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';
import '../collection/collection_support.dart' show progress;

void main() {
  test('an episode survives the trip through the shared history', () {
    final watched = watchedFilm(breakingBad, season: 2, episode: 5);
    final shared = filmAsProgress(watched);
    final target = filmTargetIn(shared)!;
    expect(target, watched.target);
    expect(filmFromProgress(shared, target), watched);
    expect(filmTargetIn(progress(7)), isNull);
  });

  test('the shared rows name the season or simply the film', () {
    final episode = filmAsProgress(
      watchedFilm(breakingBad, season: 2, episode: 5),
    );
    expect(progressMeta(episode), 'Musim 2 · Ep 5');
    expect(progressMeta(filmAsProgress(watchedFilm(dune))), 'Film');
    expect(progressMeta(progress(7)), 'Episode 2');
  });

  test('a history row opens the film player where it was left', () {
    final row = filmAsProgress(watchedFilm(breakingBad, season: 2, episode: 5));
    expect(historyRoute(row), Routes.filmWatch);
    final request = historyRequest(row) as WatchRequest;
    expect(request.film, (reference: breakingBad, season: 2));
    expect(request.episode, 5);
    expect(request.startAt, const Duration(minutes: 10));
  });

  test(
    'every new try asks for the next player and later films follow',
    () async {
      final gateway = FakeFilmGateway();
      final turns = FilmTurns();
      FilmLoader loader() => FilmLoader(
        gateway: gateway,
        place: (reference: dune, season: 0),
        episodes: () async => const [],
        turns: turns,
      );
      final reference = MediaRefDto(
        kind: MediaRefKind.source,
        id: BigInt.zero,
        source: 'film',
        item: 'movie:1',
      );
      final films = loader();
      final loaded = await films.loader.load(reference, 1);
      expect(loaded.retry, RetryPlan.patient);
      await films.loader.refresh(loaded);
      await films.loader.refresh(loaded);
      await loader().loader.load(reference, 1);
      expect(gateway.attempts, [0, 1, 2, 2]);
      expect(gateway.opened.toSet().single.reference.kind, FilmKindDto.movie);
    },
  );
}
