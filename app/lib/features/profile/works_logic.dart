import '../../core/genre_names.dart';
import '../../core/job_names.dart';
import '../../core/labels.dart';
import '../../src/rust/dto/profile.dart';
import '../../widgets/wide_card.dart';

const _mainRole = 'MAIN';
const _notYetOut = 'NOT_YET_RELEASED';
const soonHeading = 'Segera';
const unknownYearHeading = 'Tahun belum diketahui';

typedef WorkRow = ({AppearanceDto item, VoicedCharacterDto? voiced});
typedef WorkYear = ({String heading, List<WorkRow> rows});

List<WorkRow> voicedRows(List<AppearanceDto> items) => [
  for (final item in items)
    for (final one in item.voiced) (item: item, voiced: one),
];

List<WorkRow> workRows(List<AppearanceDto> items) => [
  for (final item in items)
    if (item.voiced.isEmpty || (item.credit ?? '').isNotEmpty)
      (item: item, voiced: null),
];

String _headingOf(WorkRow row) {
  final media = row.item.media;
  if (media.year case final year?) return '$year';
  return media.status == _notYetOut ? soonHeading : unknownYearHeading;
}

int _rankOf(String heading) => switch (heading) {
  soonHeading => 1 << 20,
  unknownYearHeading => -1,
  _ => int.parse(heading),
};

List<WorkYear> yearsOf(List<WorkRow> rows) {
  final years = <String, List<WorkRow>>{};
  for (final row in rows) {
    years.putIfAbsent(_headingOf(row), () => []).add(row);
  }
  final headings = years.keys.toList()
    ..sort((one, two) => _rankOf(two).compareTo(_rankOf(one)));
  return [
    for (final heading in headings) (heading: heading, rows: years[heading]!),
  ];
}

String partLabel(String role) =>
    role.toUpperCase() == _mainRole ? 'Tokoh utama' : roleLabel(role);

String? _deedOf(AppearanceDto item) {
  final credit = item.credit;
  if (credit != null && credit.isNotEmpty) return jobLabel(credit);
  final role = item.role;
  if (item.characters.isNotEmpty) return item.characters.join(', ');
  return role == null ? null : partLabel(role);
}

WideCardData workCard(WorkRow row) {
  final item = row.item;
  final media = item.media;
  final format = formatLabel(media.format);
  final voiced = row.voiced;
  final deed = voiced == null
      ? _deedOf(item)
      : switch (voiced.role) {
          final role? => partLabel(role),
          null => null,
        };
  return WideCardData(
    title: voiced?.name ?? media.titleRomaji,
    wideUrl: item.bannerUrl,
    coverUrl: item.coverHdUrl ?? media.coverUrl,
    score: media.score,
    lead: deed ?? format,
    note: deed == null ? null : format,
    hot: voiced == null
        ? deed != null
        : voiced.role?.toUpperCase() == _mainRole,
    extra: voiced == null ? null : media.titleRomaji,
    genres: media.genres.map(genreLabel).join(' · '),
    plot: item.synopsis,
  );
}

String worksHeading(ProfileKindDto kind, {required bool voices}) =>
    switch (kind) {
      _ when voices => 'Di balik layar',
      ProfileKindDto.character => 'Muncul di',
      ProfileKindDto.staff => 'Karya',
      ProfileKindDto.studio => 'Karya studio',
    };
