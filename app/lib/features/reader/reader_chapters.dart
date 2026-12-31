import 'package:flutter/widgets.dart';

import '../../core/number_text.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../detail/episode_window.dart';
import '../detail/units/chapter_tile.dart';
import '../settings/sheets/settings_sheet.dart';

const _row = 58.0;
const _gap = 2.0;
const _outer = Radius.circular(20);
const _inner = Radius.circular(4);
const _rowsAbove = 3;

Future<void> showChapterPanel(
  BuildContext context, {
  required List<UnitDto> units,
  required double current,
  required ValueChanged<UnitDto> onPick,
  MediaKindDto kind = MediaKindDto.manga,
}) {
  final sorted = sortedUnits(units, descending: false);
  final at = indexOfNumber(sorted, current) ?? 0;
  return showSettingsSheet<void>(
    context: context,
    title: '${groupedNumber(sorted.length)} chapter',
    beside: true,
    builder: (sheet) => _Chapters(
      units: sorted,
      kind: kind,
      at: at,
      onPick: (unit) {
        Navigator.of(sheet).pop();
        onPick(unit);
      },
    ),
  );
}

class _Chapters extends StatefulWidget {
  const _Chapters({
    required this.units,
    required this.kind,
    required this.at,
    required this.onPick,
  });

  final List<UnitDto> units;
  final MediaKindDto kind;
  final int at;
  final ValueChanged<UnitDto> onPick;

  @override
  State<_Chapters> createState() => _ChaptersState();
}

class _ChaptersState extends State<_Chapters> {
  late final ScrollController _scroll = ScrollController(
    initialScrollOffset: (widget.at - _rowsAbove).clamp(0, widget.at) * _row,
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  BorderRadius _shape(int index) => BorderRadius.vertical(
    top: index == 0 ? _outer : _inner,
    bottom: index == widget.units.length - 1 ? _outer : _inner,
  );

  @override
  Widget build(BuildContext context) => ListView.builder(
    key: const Key('episodes-list'),
    controller: _scroll,
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    itemExtent: MediaQuery.textScalerOf(context).scale(_row).ceilToDouble(),
    itemCount: widget.units.length,
    itemBuilder: (context, index) {
      final unit = widget.units[index];
      return Padding(
        padding: const EdgeInsets.only(bottom: _gap),
        child: ChapterTile(
          unit: unit,
          kind: widget.kind,
          progress: null,
          current: index == widget.at,
          marked: false,
          shape: _shape(index),
          onTap: () => widget.onPick(unit),
        ),
      );
    },
  );
}
