import '../../core/country_names.dart';
import '../../core/dates.dart';
import '../../core/number_text.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../src/rust/dto/film_facts.dart';
import '../../src/rust/dto/films.dart';
import '../detail/info/info_rows.dart';
import '../watch/player/subtitle_language_names.dart';

String upcomingLabel(UpcomingEpisodeDto episode) =>
    'Musim ${episode.season} episode ${episode.number}, '
    '${formatDay(episode.airDay)}';

String? _money(int? dollars) =>
    dollars == null || dollars <= 0 ? null : 'US\$${roundNumber(dollars)}';

String? _span(FilmFactsDto facts, {required bool series}) {
  final first = facts.firstDay;
  if (first == null) return null;
  final begin = dateOfDay(first);
  if (!series) return formatDate(begin);
  final last = facts.lastDay;
  return switch (facts.status) {
    FilmStatusDto.ended || FilmStatusDto.cancelled when last != null =>
      formatSpan(begin, dateOfDay(last)),
    FilmStatusDto.running => 'Sejak ${formatDate(begin)}',
    _ => formatDate(begin),
  };
}

List<String> _firms(FilmFactsDto facts, {required bool network}) {
  final named = [
    for (final firm in facts.firms)
      if (firm.isNetwork == network) firm.name,
  ];
  final all = named.isNotEmpty
      ? named
      : network
      ? facts.networks
      : facts.studios;
  return all.take(mostStudios).toList();
}

List<InfoRow> filmInfoRows(FilmDetailDto detail) {
  final facts = detail.facts;
  final series = detail.card.reference.kind == FilmKindDto.series;
  final episodes = facts.episodeCount;
  final upcoming = facts.upcoming;
  return [
    ?infoRow(
      InfoField.aired,
      series ? 'Tayang' : 'Rilis',
      _span(facts, series: series) ?? detail.card.year,
    ),
    ?infoRow(
      InfoField.latest,
      'Tayang berikutnya',
      upcoming == null ? null : upcomingLabel(upcoming),
    ),
    ?infoRow(
      InfoField.amount,
      'Jumlah',
      series && episodes != null && episodes > 0 ? '$episodes episode' : null,
    ),
    ?infoRow(InfoField.networks, 'Jaringan', _firms(facts, network: true)),
    ?infoRow(
      InfoField.makers,
      series ? 'Kreator' : 'Sutradara',
      facts.crew.isEmpty ? facts.makers : null,
    ),
    ?infoRow(InfoField.studios, 'Studio', _firms(facts, network: false)),
    ?infoRow(InfoField.countries, 'Negara', [
      for (final country in facts.countries)
        countryName(country.code, country.name),
    ]),
    ?infoRow(
      InfoField.language,
      'Bahasa',
      subtitleLanguageNames[facts.language],
    ),
    ?infoRow(InfoField.age, 'Batas usia', facts.ageRating),
    ?infoRow(InfoField.cost, 'Biaya', _money(facts.cost)),
    ?infoRow(InfoField.gross, 'Pendapatan', _money(facts.gross)),
  ];
}
