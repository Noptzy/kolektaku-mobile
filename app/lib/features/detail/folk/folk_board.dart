import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../core/theme/screen_room.dart';
import '../../../widgets/column_snap.dart';
import '../../../widgets/section_box.dart';
import 'folk.dart';
import 'folk_tile.dart';

const _gap = 8.0;
const _rows = 3;
const _columnShare = 0.86;
const _leastWidth = 280.0;
const _leastPairWidth = 380.0;
const _twoLines = 40.0;

class FolkBoard extends StatelessWidget {
  const FolkBoard({
    super.key,
    required this.title,
    required this.entries,
    this.paired = false,
  });

  final String title;
  final List<FolkEntry> entries;
  final bool paired;

  Widget _tile(FolkEntry entry) {
    final voice = entry.voice;
    return voice == null
        ? FolkTile(key: ValueKey(entry.main.id), one: entry.main)
        : FolkPair(main: entry.main, voice: voice);
  }

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    return SectionBox(
      title: title,
      bleeds: !wide,
      child: wide ? _grid() : _strip(context),
    );
  }

  Widget _strip(BuildContext context) {
    final sides = ScreenRoom.of(context).sides;
    final scaler = MediaQuery.textScalerOf(context);
    final tall = max(folkFaceSize, scaler.scale(_twoLines)) + folkInset * 2;
    final rows = min(_rows, entries.length);
    final columns = (entries.length / _rows).ceil();
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth - sides.horizontal;
        final width = columns == 1 ? room : room * _columnShare;
        return SizedBox(
          height: tall * rows + _gap * (rows - 1),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: ColumnSnap(step: width + _gap),
            padding: sides,
            itemCount: columns,
            separatorBuilder: (_, _) => const SizedBox(width: _gap),
            itemBuilder: (context, column) => SizedBox(
              width: width,
              child: Column(
                spacing: _gap,
                children: [
                  for (final entry in entries.skip(column * _rows).take(_rows))
                    SizedBox(height: tall, child: _tile(entry)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _grid() => LayoutBuilder(
    builder: (context, box) {
      final least = paired ? _leastPairWidth : _leastWidth;
      final columns = max(1, ((box.maxWidth + _gap) / (least + _gap)).floor());
      final width = (box.maxWidth - _gap * (columns - 1)) / columns;
      return Wrap(
        spacing: _gap,
        runSpacing: _gap,
        children: [
          for (final entry in entries)
            SizedBox(width: width, child: _tile(entry)),
        ],
      );
    },
  );
}
