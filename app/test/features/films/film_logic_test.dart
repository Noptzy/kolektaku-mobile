import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/features/films/film_cards.dart';
import 'package:kolektaku/features/films/film_info.dart';
import 'package:kolektaku/features/films/film_loader.dart';
import 'package:kolektaku/features/films/film_plan.dart';
import 'package:kolektaku/features/films/film_watch_progress.dart';
import 'package:kolektaku/features/films/season_picker.dart';
import 'package:kolektaku/features/watch/watch_labels.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/src/rust/dto/film_detail.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/media.dart';

import '../../support/fake_film_gateway.dart';

FilmSeasonDto _season(int number, int count, [String name = '']) =>
    FilmSeasonDto(number: number, name: name, episodeCount: count);

FilmDetailDto _detail(
  FilmRefDto film, [
  List<FilmSeasonDto> seasons = const [],
]) => FilmDetailDto(
  card: filmNamed('Judul', film),
  overview: '',
  genres: const [],
  seasons: seasons,
  facts: noFacts,
  cast: const [],
  related: const [],
);

WatchRequest _request(FilmRefDto film, {int season = 0, double episode = 1}) =>
    WatchRequest(
      reference: filmReference(film),
      kind: MediaKindDto.anime,
      title: 'Judul',
      episode: episode,
      film: (reference: film, season: season),
    );

void main() {
  group('planFilm', () {
    test('a movie starts or goes on', () {
      expect(planFilm(_detail(dune), const []).label, 'Tonton film');
      expect(
        planFilm(_detail(dune), [watchedFilm(dune)]).label,
        'Lanjut menonton',
      );
      expect(
        planFilm(_detail(dune), [watchedFilm(dune, finished: true)]).label,
        'Tonton film',
      );
    });

    test('a series goes to the next episode and the next season', () {
      final detail = _detail(breakingBad, [_season(1, 7), _season(2, 13)]);
      expect(planFilm(detail, const []).label, 'Tonton episode 1');
      FilmPlan after(int season, int episode, {bool finished = true}) =>
          planFilm(detail, [
            watchedFilm(
              breakingBad,
              season: season,
              episode: episode,
              finished: finished,
            ),
          ]);
      expect(after(1, 3, finished: false).label, 'Lanjut musim 1 ep 3');
      expect(after(1, 3).label, 'Lanjut musim 1 ep 4');
      expect(after(1, 7).label, 'Lanjut musim 2 ep 1');
      expect(after(2, 13).label, 'Lanjut musim 2 ep 13');
    });

    test('a series without seasons has nothing to play', () {
      final plan = planFilm(_detail(breakingBad), const []);
      expect(plan.target, isNull);
      expect(plan.label, 'Belum tayang');
    });
  });

  test('labels tell a film from an episode', () {
    expect(unitTag(_request(dune), 1), 'Film');
    expect(unitTag(_request(breakingBad, season: 2), 5), startsWith('Musim 2'));
    expect(seasonLabel(_season(1, 7, 'Season 1')), 'Musim 1');
    expect(seasonLabel(_season(3, 7, 'Akhir')), 'Musim 3: Akhir');
    expect(filmLength(167), '2 jam 47 menit');
    expect(filmLength(120), '2 jam');
    expect(filmLength(45), '45 menit');
  });

  test('progress is split per season', () {
    final watched = [
      watchedFilm(breakingBad, season: 1, episode: 2),
      watchedFilm(breakingBad, season: 2, episode: 4),
    ];
    expect(seasonProgress(watched, 2).keys, [4.0]);
    expect(filmShare(watched.first), 0.1);
    expect(waitingCard(watched.first).latestLabel, 'Musim 1 · Ep 2');
  });

  group('FilmLoader', () {
    FilmLoader loaderOf(FakeFilmGateway gateway, FilmRefDto film, int season) =>
        FilmLoader(
          gateway: gateway,
          place: (reference: film, season: season),
          episodes: () => gateway.episodes(film.id, season),
        );

    test('opens the asked episode and keeps its page', () async {
      final gateway = FakeFilmGateway();
      final films = loaderOf(gateway, breakingBad, 2);
      final load = await films.loader.load(filmReference(breakingBad), 5);
      final url = load.stream.set.sources.single.url;
      expect(gateway.opened.single.season, 2);
      expect(gateway.opened.single.episode, 5);
      expect(films.pages.pageOf(url)!.allowedHosts, ['player.test']);
      expect(films.pages.pageOf('lain'), isNull);
    });

    test('a title that cannot play is asked once', () async {
      final gateway = FakeFilmGateway()..openError = StateError('tidak ada');
      final films = loaderOf(gateway, dune, 0);
      await expectLater(
        films.loader.load(filmReference(dune), 1),
        throwsA(anything),
      );
      expect(gateway.opened, hasLength(1));
      expect(gateway.opened.single.episode, 0);
    });
  });

  group('FilmWatchProgress', () {
    test('goes on where the same episode stopped', () async {
      final gateway = FakeFilmGateway()
        ..watched = [
          watchedFilm(breakingBad, season: 1, episode: 2),
          watchedFilm(breakingBad, season: 1, episode: 3, finished: true),
          watchedFilm(breakingBad, season: 1, episode: 4, position: 3),
        ];
      final progress = FilmWatchProgress(gateway);
      Future<Duration?> at(double episode) =>
          progress.resumeAt(_request(breakingBad, season: 1, episode: episode));
      expect(await at(2), const Duration(minutes: 10));
      expect(await at(3), isNull);
      expect(await at(4), isNull);
      expect(await at(9), isNull);
    });

    test('saves under the film itself', () async {
      final gateway = FakeFilmGateway();
      await FilmWatchProgress(gateway).save(
        _request(dune),
        const Duration(seconds: 90),
        const Duration(seconds: 900),
      );
      final saved = gateway.saved.single;
      expect(saved.target.reference, dune);
      expect(saved.target.episode, 0);
      expect(saved.positionSecs, 90);
    });
  });
}
