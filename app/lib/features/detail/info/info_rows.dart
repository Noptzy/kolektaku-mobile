import '../../../core/country_names.dart';
import '../../../core/dates.dart';
import '../../../core/number_text.dart';
import '../../../core/theme_names.dart';
import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../face/title_facts.dart';

const mostStudios = 2;

enum InfoField {
  aired,
  season,
  amount,
  volumes,
  networks,
  makers,
  studios,
  source,
  countries,
  language,
  age,
  cost,
  gross,
  fans,
  likes,
  themes,
  kind,
  origin,
  latest,
}

class InfoRow {
  const InfoRow(this.field, this.name, this.values, {this.wide = false});

  final InfoField field;
  final String name;
  final List<String> values;
  final bool wide;

  String get text => values.join(', ');
}

InfoRow? infoRow(
  InfoField field,
  String name,
  Object? value, {
  bool wide = false,
}) {
  final values = switch (value) {
    final List<String> many => many,
    final String one => [one],
    final int count when count > 0 => ['$count'],
    _ => const <String>[],
  };
  final said = [
    for (final one in values)
      if (one.isNotEmpty) one,
  ];
  return said.isEmpty ? null : InfoRow(field, name, said, wide: wide);
}

String? sourceMaterial(String? source) => switch (source?.toUpperCase()) {
  null || '' => null,
  'MANGA' => 'Manga',
  'ORIGINAL' => 'Cerita asli',
  'LIGHT_NOVEL' => 'Novel ringan',
  'VISUAL_NOVEL' => 'Novel visual',
  'WEB_NOVEL' => 'Novel web',
  'NOVEL' => 'Novel',
  'VIDEO_GAME' || 'GAME' => 'Gim',
  'DOUJINSHI' => 'Doujinshi',
  'ANIME' => 'Anime',
  'COMIC' => 'Komik',
  'LIVE_ACTION' => 'Film atau series',
  'PICTURE_BOOK' => 'Buku bergambar',
  'MULTIMEDIA_PROJECT' => 'Proyek multimedia',
  _ => 'Lainnya',
};

String? _people(int? count) =>
    count == null || count < 1 ? null : '${shortNumber(count)} orang';

String? _seasonText(String? season, int? year) {
  final name = seasonName(season);
  if (name == null || year == null) return null;
  return '${name[0].toUpperCase()}${name.substring(1)} $year';
}

bool? _running(String? status) => switch (status?.toUpperCase()) {
  'RELEASING' => true,
  'FINISHED' || 'CANCELLED' => false,
  _ => null,
};

List<InfoRow> mediaInfoRows(MediaDetailDto detail, MediaKindDto kind) {
  final summary = detail.summary;
  final country = summary.countryOfOrigin;
  final aired = runningTime(
    detail.startDate,
    detail.endDate,
    running: _running(summary.status),
  );
  return [
    ?infoRow(
      InfoField.aired,
      kind == MediaKindDto.anime ? 'Tayang' : 'Terbit',
      aired ?? summary.year,
    ),
    ?infoRow(
      InfoField.season,
      'Musim tayang',
      _seasonText(detail.season, detail.startDate.year ?? summary.year),
    ),
    ?infoRow(InfoField.amount, 'Jumlah', unitAmount(summary.unitCount, kind)),
    ?infoRow(InfoField.volumes, 'Volume', detail.volumes),
    ?infoRow(InfoField.studios, 'Studio', [
      for (final studio in detail.studios.take(mostStudios)) studio.name,
    ]),
    ?infoRow(InfoField.source, 'Diangkat dari', sourceMaterial(detail.source)),
    ?infoRow(
      InfoField.countries,
      'Negara',
      country == null ? null : countryName(country, country),
    ),
    ?infoRow(InfoField.fans, 'Disimpan', _people(detail.fans)),
    ?infoRow(InfoField.likes, 'Disukai', _people(detail.likes)),
    ?infoRow(
      InfoField.themes,
      'Tema',
      detail.themes.map(themeLabel).toSet().toList(),
      wide: true,
    ),
  ];
}

List<InfoRow> siteInfoRows(SiteDetailDto site) => [
  ?infoRow(InfoField.kind, 'Tipe', site.typeText),
  ?infoRow(InfoField.aired, 'Tahun', site.year),
  ?infoRow(InfoField.origin, 'Asal', site.origin),
  ?infoRow(InfoField.latest, 'Terbaru', site.latestLabel),
];
