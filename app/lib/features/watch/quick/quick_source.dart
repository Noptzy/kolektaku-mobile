import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../src/rust/dto/credits.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../../detail/release_note.dart';

const quickSource = 'quick';
const quickLabel = 'Sumber cepat';
const quickSummary =
    'Paling cepat mulai, dengan subtitle Indonesia bila tersedia.';

final quickAnimeProvider = Provider<bool>((ref) => true);

int _airedCount(MediaDetailDto detail) {
  final coming = detail.nextAiring?.episode;
  if (coming != null) return coming - 1;
  return detail.summary.unitCount ?? 0;
}

UnitsDto? quickUnitsOf(DetailViewDto? view, MediaKindDto kind) {
  final detail = view?.catalog?.detail;
  if (detail == null || kind != MediaKindDto.anime) return null;
  if (isUnreleased(detail.summary.status)) return null;
  final count = _airedCount(detail);
  if (count <= 0) return null;
  return UnitsDto(
    source: quickSource,
    item: '',
    units: [
      for (var number = 1; number <= count; number++)
        UnitDto(
          id: '$number',
          number: number.toDouble(),
          label: 'Episode $number',
        ),
    ],
  );
}

bool hasManualSource(DetailViewDto? view) =>
    view?.catalog?.sources.any((link) => link.manual) ?? false;

SourceLinkDto quickLink(int count) => SourceLinkDto(
  source: quickSource,
  sourceName: quickLabel,
  item: '',
  confidence: 1,
  unitCount: count,
  manual: false,
  needsHint: false,
  variants: const [],
);
