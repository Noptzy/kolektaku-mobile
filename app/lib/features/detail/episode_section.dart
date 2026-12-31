import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/library.dart';
import '../../src/rust/dto/media.dart';
import '../../src/rust/dto/sources.dart';
import '../../widgets/even_row.dart';
import '../../widgets/pick_strip.dart';
import '../../widgets/reveal_row.dart';
import 'episode_info_map.dart';
import 'episode_window.dart';
import 'units/number_board.dart';
import 'units/unit_shape.dart';
import 'units/unit_tile.dart';
import 'units/units_head.dart';

const _jumpFrom = 100;

class EpisodeSection extends StatefulWidget {
  const EpisodeSection({
    super.key,
    required this.units,
    required this.kind,
    required this.progress,
    required this.descending,
    required this.onToggleOrder,
    required this.onOpen,
    this.focus,
    this.infos = const {},
    this.nowPlaying,
    this.playingKey,
    this.art,
    this.sides,
  });

  final List<UnitDto> units;
  final MediaKindDto kind;
  final Map<double, ProgressDto> progress;
  final bool descending;
  final VoidCallback onToggleOrder;
  final ValueChanged<UnitDto> onOpen;
  final double? focus;
  final EpisodeInfos infos;
  final double? nowPlaying;
  final Key? playingKey;
  final String? art;
  final EdgeInsets? sides;

  @override
  State<EpisodeSection> createState() => _EpisodeSectionState();
}

class _EpisodeSectionState extends State<EpisodeSection> {
  late int _part = _partOf(widget.nowPlaying ?? widget.focus);
  final GlobalKey _markedRow = GlobalKey();
  double? _marked;
  bool _wrong = false;

  List<UnitDto> get _sorted => sortedUnits(widget.units, descending: false);

  int _partOf(double? number) => number == null
      ? 0
      : windowIndexOf(_sorted, number, partSize(widget.kind));

  @override
  void didUpdateWidget(EpisodeSection old) {
    super.didUpdateWidget(old);
    final playing = widget.nowPlaying;
    if (playing == null || playing == old.nowPlaying) return;
    _part = _partOf(playing);
    _marked = null;
  }

  GlobalKey _rowKeyOf(double number) {
    final playing = widget.playingKey;
    return number == widget.nowPlaying && playing is GlobalKey
        ? playing
        : _markedRow;
  }

  void _jump(double? wanted) {
    final at = wanted == null ? null : indexOfNumber(_sorted, wanted);
    setState(() {
      _wrong = at == null;
      if (at == null) return;
      _part = at ~/ partSize(widget.kind);
      _marked = wanted;
    });
    if (at != null) revealRow(context, _rowKeyOf(wanted!));
  }

  @override
  Widget build(BuildContext context) {
    final sorted = _sorted;
    final sides = widget.sides ?? ScreenRoom.of(context).sides;
    if (isBareList(sorted, widget.infos, widget.kind)) {
      return NumberBoard(
        units: sorted,
        progress: widget.progress,
        current: widget.nowPlaying ?? widget.focus,
        playingKey: widget.nowPlaying == null ? null : widget.playingKey,
        onOpen: widget.onOpen,
        sides: sides,
      );
    }
    final parts = windowsFor(sorted.length, partSize(widget.kind));
    final part = parts.isEmpty ? 0 : _part.clamp(0, parts.length - 1);
    final slice = parts.isEmpty
        ? sorted
        : sorted.sublist(parts[part].start, parts[part].end);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(child: _head(sorted, sides)),
        if (parts.isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: PickStrip(
                key: const Key('episode-windows'),
                labels: [for (final one in parts) one.label(sorted)],
                selected: part,
                sides: sides,
                onPick: (picked) => setState(() {
                  _part = picked;
                  _marked = null;
                }),
              ),
            ),
          ),
        SliverPadding(
          padding: sides,
          sliver: _list(widget.descending ? slice.reversed.toList() : slice),
        ),
      ],
    );
  }

  Widget _head(List<UnitDto> sorted, EdgeInsets sides) => UnitsHead(
    count: sorted.length,
    unit: widget.kind == MediaKindDto.anime ? 'episode' : 'chapter',
    sides: sides,
    descending: widget.descending,
    onToggleOrder: widget.onToggleOrder,
    wrong: _wrong,
    onJump: sorted.length > _jumpFrom ? _jump : null,
    onTyping: () {
      if (_wrong) setState(() => _wrong = false);
    },
  );

  Widget _list(List<UnitDto> units) => SliverLayoutBuilder(
    builder: (context, box) {
      final shape = UnitShape.of(
        room: box.crossAxisExtent,
        wide: ScreenRoom.of(context).wide,
        isBook: widget.kind != MediaKindDto.anime,
      );
      final rows = (units.length / shape.columns).ceil();
      return SliverList.separated(
        itemCount: rows,
        separatorBuilder: (_, _) => SizedBox(height: shape.gap),
        itemBuilder: (context, row) {
          final start = row * shape.columns;
          final tiles = [
            for (final (step, unit)
                in units.skip(start).take(shape.columns).indexed)
              _tile(unit, shape.cornersOf(start + step, units.length)),
          ];
          return shape.columns == 1
              ? tiles.single
              : EvenRow(
                  columns: shape.columns,
                  gap: shape.gap,
                  children: tiles,
                );
        },
      );
    },
  );

  Widget _tile(UnitDto unit, BorderRadius corners) {
    final playing = unit.number == widget.nowPlaying;
    return UnitTile(
      key: playing
          ? widget.playingKey
          : unit.number == _marked
          ? _markedRow
          : ValueKey(unit.number),
      unit: unit,
      kind: widget.kind,
      progress: widget.progress,
      infos: widget.infos,
      art: widget.art,
      current: playing,
      marked: unit.number == _marked,
      shape: corners,
      onTap: () => widget.onOpen(unit),
    );
  }
}
