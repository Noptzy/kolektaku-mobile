import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../home/resume_card.dart';
import 'episode_info_map.dart';

const episodesPerPart = 100;
const chaptersPerPart = 50;
const tilesPerPage = 100;
const _fewUnits = 6;

int partSize(MediaKindDto kind) =>
    kind == MediaKindDto.anime ? episodesPerPart : chaptersPerPart;

bool isBareList(List<UnitDto> units, EpisodeInfos infos, MediaKindDto kind) =>
    kind == MediaKindDto.anime &&
    units.length > _fewUnits &&
    units.every((unit) {
      final info = infos[unit.number];
      return info == null ||
          info.title.trim().isEmpty && (info.thumbnailUrl ?? '').isEmpty;
    });

class UnitWindow {
  const UnitWindow({required this.start, required this.end});

  final int start;
  final int end;

  String label(List<UnitDto> units, {String joint = '-'}) =>
      '${unitText(units[start].number)}$joint${unitText(units[end - 1].number)}';
}

List<UnitDto> sortedUnits(List<UnitDto> units, {required bool descending}) {
  final copy = [...units]..sort((a, b) => a.number.compareTo(b.number));
  return descending ? copy.reversed.toList() : copy;
}

List<UnitWindow> windowsFor(int count, int size) {
  if (count <= size) return const [];
  return [
    for (var start = 0; start < count; start += size)
      UnitWindow(
        start: start,
        end: start + size > count ? count : start + size,
      ),
  ];
}

int windowIndexOf(List<UnitDto> sorted, double number, int size) {
  final at = sorted.indexWhere((unit) => unit.number == number);
  return at < 0 ? 0 : at ~/ size;
}

int? indexOfNumber(List<UnitDto> sorted, double number) {
  final at = sorted.indexWhere((unit) => unit.number == number);
  return at < 0 ? null : at;
}

UnitDto? unitAfter(List<UnitDto> units, double number) {
  final ordered = sortedUnits(units, descending: false);
  for (final unit in ordered) {
    if (unit.number > number) return unit;
  }
  return null;
}

UnitDto? unitBefore(List<UnitDto> units, double number) {
  final ordered = sortedUnits(units, descending: false);
  UnitDto? found;
  for (final unit in ordered) {
    if (unit.number >= number) break;
    found = unit;
  }
  return found;
}
