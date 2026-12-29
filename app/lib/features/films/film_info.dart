import '../../core/country_names.dart';
import '../../core/dates.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/film_facts.dart';
import '../../src/rust/dto/films.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../detail/detail_info.dart';
import '../detail/episode_info_map.dart';
import '../watch/player/subtitle_language_names.dart';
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
    ('Durasi', minutes == null ? '' : filmLength(minutes)),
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

EpisodeNotes filmNotes(List<FilmEpisodeDto> episodes) => {
  for (final episode in episodes)
    episode.number.toDouble(): (
      meta: [
        if (episode.minutes != null) filmLength(episode.minutes!),
        if (episode.airDay != null) formatDay(episode.airDay!),
      ].join(' · '),
      summary: episode.overview ?? '',
    ),
};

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
