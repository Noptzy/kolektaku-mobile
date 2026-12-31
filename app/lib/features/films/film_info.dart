import '../../core/dates.dart';
import '../../src/rust/dto/episodes.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/film_facts.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_info.dart';
import '../detail/episode_info_map.dart';
import '../detail/face/title_facts.dart';
import '../detail/season_card.dart';
import 'film_cards.dart';

DetailInfo filmInfo(FilmDetailDto detail) {
  final card = detail.card;
  return DetailInfo(
    kind: MediaKindDto.anime,
    title: card.title,
    nativeTitle: detail.originalTitle,
    coverUrl: card.posterHdUrl ?? card.posterUrl,
    bannerUrl: detail.backdropUrl,
    facts: _faceFacts(detail),
    nextUp: switch (detail.facts.upcoming) {
      final upcoming? =>
        'Episode ${upcoming.number} musim ${upcoming.season} '
            'tayang ${formatDay(upcoming.airDay)}',
      null => null,
    },
    score: card.score,
    synopsis: detail.overview,
    genres: detail.genres,
    limited: false,
    trailer: detail.trailer,
    links: detail.links,
  );
}

List<TitleFact> _faceFacts(FilmDetailDto detail) {
  final kind = detail.card.reference.kind;
  final minutes = detail.minutes;
  final status = detail.facts.status;
  return plainFacts([
    detail.card.year?.toString(),
    kind == FilmKindDto.series ? 'Series' : 'Film',
    if (detail.seasons.isNotEmpty) '${detail.seasons.length} musim',
    if (minutes != null && minutes > 0) briefLength(minutes),
    if (status == FilmStatusDto.released)
      'Tamat'
    else if (status != null)
      filmStatusLabel(status, kind),
  ]);
}

String filmStatusLabel(FilmStatusDto status, FilmKindDto kind) =>
    switch (status) {
      FilmStatusDto.planned => 'Direncanakan',
      FilmStatusDto.inProduction => 'Sedang dibuat',
      FilmStatusDto.released => 'Sudah tayang',
      FilmStatusDto.running => 'Tayang',
      FilmStatusDto.ended => 'Tamat',
      FilmStatusDto.cancelled =>
        kind == FilmKindDto.movie ? 'Batal dibuat' : 'Dihentikan',
    };

EpisodeInfos filmInfos(List<FilmEpisodeDto> episodes) => {
  for (final episode in episodes)
    episode.number.toDouble(): EpisodeInfoDto(
      number: episode.number.toDouble(),
      title: episode.title ?? '',
      thumbnailUrl: episode.thumbnailUrl,
      overview: episode.overview,
      minutes: episode.minutes,
      airDay: episode.airDay,
      score: episode.score,
    ),
};

String filmSeasonLabel(FilmSeasonDto season) {
  final name = season.name.trim();
  final plain = 'Musim ${season.number}';
  final generic = RegExp(
    r'^(season|musim)\s*(ke[-\s]*)?\d+$',
    caseSensitive: false,
  );
  return name.isEmpty || generic.hasMatch(name) ? plain : '$plain: $name';
}

List<SeasonOption<int>> filmSeasonOptions(FilmDetailDto detail) => [
  for (final season in detail.seasons)
    (
      value: season.number,
      label: filmSeasonLabel(season),
      detail: seasonFacts(season.year, season.episodeCount),
      posterUrl: season.posterUrl ?? detail.card.posterUrl,
    ),
];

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
