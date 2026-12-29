import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_info.dart';
import 'film_cards.dart';

String filmLength(int minutes) {
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  if (hours == 0) return '$rest menit';
  return rest == 0 ? '$hours jam' : '$hours jam $rest menit';
}

DetailInfo filmInfo(FilmDetailDto detail) {
  final card = detail.card;
  final minutes = detail.minutes;
  final seasons = detail.seasons.length;
  return DetailInfo(
    kind: MediaKindDto.anime,
    title: card.title,
    altTitle: detail.originalTitle,
    coverUrl: card.posterUrl,
    bannerUrl: detail.backdropUrl,
    meta: [
      if (card.year != null) '${card.year}',
      if (minutes != null) filmLength(minutes),
      if (seasons > 0) '$seasons musim',
    ].join(' · '),
    score: card.score,
    synopsis: detail.overview,
    genres: detail.genres,
    limited: false,
    trailer: detail.trailer,
  );
}

Map<double, ProgressDto> seasonProgress(
  List<FilmProgressDto> watched,
  int season,
) {
  return {
    for (final entry in watched)
      if (entry.target.season == season)
        entry.target.episode.toDouble(): ProgressDto(
          reference: filmReference(entry.target.reference),
          kind: MediaKindDto.anime,
          unitNumber: entry.target.episode.toDouble(),
          title: entry.title,
          position: entry.positionSecs,
          length: entry.lengthSecs,
          updatedAtSecs: BigInt.zero,
          completed: entry.finished,
        ),
  };
}
