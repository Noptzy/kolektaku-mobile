import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:kolektaku/core/routes.dart';
import 'package:kolektaku/features/detail/detail_request.dart';
import 'package:kolektaku/features/films/film_progress.dart';
import 'package:kolektaku/features/films/film_watch.dart';
import 'package:kolektaku/features/watch/episode_loader.dart';
import 'package:kolektaku/features/watch/player/playback_engine.dart';
import 'package:kolektaku/features/watch/watch_progress.dart';
import 'package:kolektaku/features/watch/watch_providers.dart';
import 'package:kolektaku/features/watch/watch_request.dart';
import 'package:kolektaku/platform/stream_resolver.dart';
import 'package:kolektaku/src/rust/dto/films.dart';
import 'package:kolektaku/src/rust/dto/sources.dart';
import 'package:kolektaku/src/rust/dto/stream.dart';
import 'package:kolektaku/src/rust/dto/stream_extras.dart';

import '../features/watch/fake_engine.dart';
import '../features/watch/watch_fixtures.dart';
import 'sample_detail.dart';
import 'sample_film_detail.dart';
import 'screen_harness.dart';

typedef SampleWatch = ({
  ScreenHarness harness,
  ({String path, Object extra}) place,
  List<Override> extra,
  PictureEngine engine,
  Duration at,
});

const _filmAt = Duration(minutes: 18, seconds: 27);
const _watched = {'tonton': 'detail', 'tonton-film': 'bioskop'};

class _NoProgress implements WatchProgress {
  const _NoProgress();

  @override
  Future<Duration?> resumeAt(WatchRequest request) async => null;

  @override
  Future<void> save(
    WatchRequest request,
    Duration position,
    Duration length,
  ) async {}
}

class PictureEngine extends FakeEngine {
  PictureEngine(this.url);

  final String? url;

  @override
  Future<void> open(
    PlayableSource source, {
    Duration start = Duration.zero,
  }) async => emit(position: start, playing: false);

  @override
  Widget get view => switch (url) {
    final address? => CachedNetworkImage(imageUrl: address, fit: BoxFit.cover),
    null => super.view,
  };
}

ResolvedStream _stream() => ResolvedStream(
  set: StreamSetDto(
    sources: streamOf('contoh').set.sources,
    headers: const [],
    subtitles: const [
      SubtitleDto(
        label: 'Indonesian',
        language: 'id',
        variant: 'full',
        url: 'https://img.test/a.vtt',
        isDefault: true,
      ),
    ],
    skips: const [],
  ),
  headers: const {},
);

EpisodeLoader _loader(UnitsDto units) => EpisodeLoader(
  open:
      ({
        required reference,
        required episode,
        preferred,
        required exclude,
        audio,
      }) async =>
          playbackOn('contoh', episode: episode, servers: 4, variants: true),
  resolve: ({required source, required episodeId, required server}) async =>
      _stream(),
  units: ({required reference, source}) async => units,
);

SampleWatch sampleWatch(String name) {
  final page = samplePage(_watched[name] ?? 'film');
  final place = page.place.extra;
  if (place is FilmRefDto) return _film(page.harness, place);
  final request = place as DetailRequest;
  final detail = page.harness.catalog.detailResult!.catalog!.detail;
  final still = detail.episodes
      .where((one) => one.number == 12)
      .firstOrNull
      ?.thumbnailUrl;
  final engine = PictureEngine(still);
  return (
    harness: page.harness,
    engine: engine,
    at: const Duration(minutes: 18, seconds: 27),
    extra: [
      watchProgressProvider.overrideWithValue(const _NoProgress()),
      playbackEngineProvider.overrideWithValue(() => engine),
      episodeLoaderProvider.overrideWithValue(
        _loader(page.harness.catalog.unitsResult!),
      ),
    ],
    place: (
      path: Routes.watch,
      extra: WatchRequest(
        reference: request.reference,
        kind: request.kind,
        title: detail.summary.titleRomaji,
        episode: 12,
        coverUrl: detail.summary.coverUrl,
        synopsis: detail.description,
        startAt: const Duration(minutes: 18, seconds: 27),
      ),
    ),
  );
}

SampleWatch _film(ScreenHarness harness, FilmRefDto film) {
  final series = film.kind == FilmKindDto.series;
  final detail = (harness.films as OneFilm).shown;
  final engine = PictureEngine(
    series ? harness.films.episodeList[2].thumbnailUrl : detail.backdropUrl,
  )..length = Duration(minutes: detail.minutes ?? 49);
  return (
    harness: harness,
    engine: engine,
    at: _filmAt,
    extra: [filmEngineProvider.overrideWithValue((_) => engine)],
    place: (
      path: Routes.filmWatch,
      extra: filmWatchRequest(
        FilmTargetDto(
          reference: film,
          season: series ? 2 : 1,
          episode: series ? 3 : 1,
        ),
        title: detail.card.title,
        coverUrl: detail.card.posterUrl,
        synopsis: detail.overview,
        startAt: _filmAt,
      ),
    ),
  );
}
