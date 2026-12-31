import 'package:flutter/widgets.dart';

import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'season_card.dart';
import 'season_picker.dart';

const _noYear = 9999;

List<MediaSummaryDto> _linked(MediaDetailDto detail, String relation) => [
  for (final entry in detail.relations)
    if (entry.relationType.toUpperCase() == relation &&
        entry.media.kind == detail.summary.kind)
      entry.media,
];

List<MediaSummaryDto> titleSeasons(
  Iterable<MediaDetailDto> details, {
  List<MediaSummaryDto> known = const [],
}) {
  final chain = [...known];
  bool listed(MediaSummaryDto media) => chain.any((one) => one.id == media.id);
  for (final detail in details) {
    if (detail.summary.kind != MediaKindDto.anime) continue;
    if (!listed(detail.summary)) chain.add(detail.summary);
    final at = chain.indexWhere((one) => one.id == detail.summary.id);
    final after = _linked(detail, 'SEQUEL').where((one) => !listed(one));
    chain.insertAll(at + 1, after.toList());
    final before = _linked(detail, 'PREQUEL').where((one) => !listed(one));
    chain.insertAll(at, before.toList());
  }
  return _byYear(chain);
}

List<MediaSummaryDto> _byYear(List<MediaSummaryDto> chain) {
  int yearOf(MediaSummaryDto one) => one.year ?? _noYear;
  final order = chain.indexed.toList()
    ..sort((a, b) {
      final years = yearOf(a.$2).compareTo(yearOf(b.$2));
      return years == 0 ? a.$1.compareTo(b.$1) : years;
    });
  return [for (final (_, one) in order) one];
}

List<SeasonOption<BigInt>> titleSeasonOptions(List<MediaSummaryDto> seasons) =>
    [
      for (final season in seasons)
        (
          value: season.id,
          label: season.titleRomaji,
          detail: _facts(season),
          posterUrl: season.coverUrl,
        ),
    ];

String _facts(MediaSummaryDto season) {
  final facts = seasonFacts(season.year, season.unitCount);
  return facts.isEmpty ? 'Belum tayang' : facts;
}

class TitleSeasonPicker extends StatelessWidget {
  const TitleSeasonPicker({
    super.key,
    required this.view,
    required this.onOpen,
  });

  final DetailViewDto view;
  final ValueChanged<MediaSummaryDto> onOpen;

  @override
  Widget build(BuildContext context) {
    final detail = view.catalog?.detail;
    final seasons = titleSeasons([?detail]);
    if (detail == null || seasons.length < 2) return const SizedBox.shrink();
    return SeasonPicker<BigInt>(
      options: titleSeasonOptions(seasons),
      selected: detail.summary.id,
      onPicked: (id) {
        if (id == detail.summary.id) return;
        onOpen(seasons.firstWhere((season) => season.id == id));
      },
    );
  }
}
