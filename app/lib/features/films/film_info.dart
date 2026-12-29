import '../../core/country_names.dart';
import '../../core/dates.dart';
import '../../src/rust/dto/episodes.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/film_facts.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_info.dart';
import '../detail/episode_info_map.dart';
import '../detail/season_card.dart';
import '../watch/player/subtitle_language_names.dart';
import 'film_cards.dart';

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
      if (minutes != null) formatLength(minutes),
      if (seasons > 0) '$seasons musim',
    ].join(' · '),
    score: card.score,
    synopsis: detail.overview,
    genres: detail.genres,
    limited: false,
    trailer: detail.trailer,
  );
}

String filmStatusLabel(FilmStatusDto status, FilmKindDto kind) =>
    switch (status) {
      FilmStatusDto.planned => 'Direncanakan',
      FilmStatusDto.inProduction => 'Sedang dibuat',
      FilmStatusDto.released => 'Sudah tayang',
      FilmStatusDto.running => 'Masih berlanjut',
      FilmStatusDto.ended => 'Tamat',
      FilmStatusDto.cancelled =>
        kind == FilmKindDto.movie ? 'Batal dibuat' : 'Dihentikan',
    };

String upcomingLabel(UpcomingEpisodeDto episode) =>
    'Musim ${episode.season} episode ${episode.number}, '
    '${formatDay(episode.airDay)}';

List<(String, String)> filmInfoRows(FilmDetailDto detail) {
  final facts = detail.facts;
  final kind = detail.card.reference.kind;
  final series = kind == FilmKindDto.series;
  final status = facts.status;
  final minutes = detail.minutes;
  final score = detail.card.score;
  final upcoming = facts.upcoming;
  final first = facts.firstDay;
  final last = facts.lastDay;
  final over =
      status == FilmStatusDto.ended || status == FilmStatusDto.cancelled;
  final rows = <(String, String)>[
    ('Format', series ? 'Series' : 'Film'),
    ('Status', status == null ? '' : filmStatusLabel(status, kind)),
    if (upcoming != null) ('Tayang berikutnya', upcomingLabel(upcoming)),
    (series ? 'Mulai' : 'Rilis', first == null ? '' : formatDay(first)),
    if (series && over && last != null) ('Selesai', formatDay(last)),
    if (series && detail.seasons.isNotEmpty)
      ('Musim', '${detail.seasons.length}'),
    if (series && facts.episodeCount != null)
      ('Episode', '${facts.episodeCount}'),
    ('Durasi', minutes == null ? '' : formatLength(minutes)),
    (series ? 'Kreator' : 'Sutradara', facts.makers.join(', ')),
    ('Batas usia', facts.ageRating ?? ''),
    ('Tayang di', facts.networks.join(', ')),
    ('Studio', facts.studios.join(', ')),
    (
      'Negara',
      facts.countries
          .map((country) => countryName(country.code, country.name))
          .join(', '),
    ),
    ('Bahasa asli', subtitleLanguageNames[facts.language] ?? ''),
    ('Skor', score == null ? '' : score.toStringAsFixed(1)),
  ];
  return rows.where((row) => row.$2.isNotEmpty).toList();
}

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
  final generic = RegExp(r'^(season|musim)\s*\d+$', caseSensitive: false);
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
