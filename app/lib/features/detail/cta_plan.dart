import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../home/resume_card.dart';
import 'episode_window.dart';

class CtaPlan {
  const CtaPlan({
    required this.label,
    this.unit,
    this.startAt,
    this.enabled = true,
    this.absent = false,
  });

  final String label;
  final UnitDto? unit;
  final Duration? startAt;
  final bool enabled;
  final bool absent;
}

const nothingToPlay = CtaPlan(
  label: 'Belum ada sumber',
  enabled: false,
  absent: true,
);

CtaPlan planCta({
  required MediaKindDto kind,
  required List<UnitDto> units,
  required ProgressDto? last,
  required bool isFilm,
  bool unreleased = false,
  String? releaseLabel,
}) {
  final anime = kind == MediaKindDto.anime;
  if (unreleased) {
    return CtaPlan(
      label: releaseLabel == null
          ? 'Belum tayang'
          : 'Belum tayang · $releaseLabel',
      enabled: false,
      absent: true,
    );
  }
  if (units.isEmpty) {
    return nothingToPlay;
  }
  final ordered = sortedUnits(units, descending: false);
  if (last == null) {
    return CtaPlan(label: anime ? 'Tonton' : 'Baca', unit: ordered.first);
  }
  final resumed = ordered.where((unit) => unit.number == last.unitNumber);
  if (!last.completed && resumed.isNotEmpty) {
    final unit = resumed.first;
    final seconds = last.position.round();
    return CtaPlan(
      label: anime && isFilm ? 'Lanjut menonton' : _resume(kind, unit),
      unit: unit,
      startAt: anime && seconds > 0 ? Duration(seconds: seconds) : null,
    );
  }
  final next = unitAfter(units, last.unitNumber);
  if (next != null) return CtaPlan(label: _resume(kind, next), unit: next);
  return CtaPlan(
    label: anime ? 'Tonton dari awal' : 'Baca dari awal',
    unit: ordered.first,
  );
}

String _resume(MediaKindDto kind, UnitDto unit) =>
    'Lanjut ${resumeMeta(kind, unit.number).toLowerCase()}';
