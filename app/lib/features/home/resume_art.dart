import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/art_providers.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/episode_info_map.dart';
import '../films/film_cards.dart';
import '../films/film_progress.dart';

typedef OpenedUnit = ({
  MediaKindDto kind,
  MediaRefDto reference,
  double number,
});

OpenedUnit openedUnit(ProgressDto progress) => (
  kind: progress.kind,
  reference: progress.reference,
  number: progress.unitNumber,
);

final resumeArtProvider = FutureProvider.family<String?, OpenedUnit>((
  ref,
  unit,
) async {
  final film = filmTargetOf(unit.reference, unit.number);
  final still = film == null
      ? await _storedStill(ref, unit)
      : await _filmStill(ref, film);
  if (still != null || unit.kind != MediaKindDto.anime) return still;
  final title = film == null ? unit.reference : filmReference(film.reference);
  final art = await ref.watch(titleArtProvider(title).future);
  return art.wides.firstOrNull;
});

Future<String?> _storedStill(Ref ref, OpenedUnit unit) async {
  final gateway = ref.watch(catalogGatewayProvider);
  try {
    final stored = await gateway.detailStored(unit.kind, unit.reference);
    final still = episodeInfosOf(stored)[unit.number]?.thumbnailUrl;
    if (still != null || unit.kind == MediaKindDto.anime) return still;
    return stored?.catalog?.detail.bannerUrl;
  } on Object {
    return null;
  }
}

Future<String?> _filmStill(Ref ref, FilmTargetDto film) async {
  if (film.reference.kind == FilmKindDto.movie) return null;
  final gateway = ref.watch(filmGatewayProvider);
  try {
    final episodes = await gateway.episodes(film.reference.id, film.season);
    return episodes
        .where((episode) => episode.number == film.episode)
        .firstOrNull
        ?.thumbnailUrl;
  } on Object {
    return null;
  }
}
