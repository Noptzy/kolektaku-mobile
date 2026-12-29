import 'package:flutter/widgets.dart';

import '../../src/rust/dto/credits.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import 'season_card.dart';
import 'season_picker.dart';

List<MediaSummaryDto> _linked(MediaDetailDto detail, String relation) => [
  for (final entry in detail.relations)
    if (entry.relationType.toUpperCase() == relation &&
        entry.media.kind == detail.summary.kind)
      entry.media,
];

List<MediaSummaryDto> titleSeasons(Iterable<MediaDetailDto> details) {
  final chain = <MediaSummaryDto>[];
  bool known(MediaSummaryDto media) => chain.any((one) => one.id == media.id);
  for (final detail in details) {
    if (detail.summary.kind != MediaKindDto.anime) continue;
    if (!known(detail.summary)) chain.add(detail.summary);
    final at = chain.indexWhere((one) => one.id == detail.summary.id);
    final after = _linked(detail, 'SEQUEL').where((one) => !known(one));
    chain.insertAll(at + 1, after.toList());
    final before = _linked(detail, 'PREQUEL').where((one) => !known(one));
    chain.insertAll(at, before.toList());
  }
  return chain;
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
