import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';

const _leastCell = 140.0;
const infoCellGap = 16.0;
const infoLineGap = 14.0;

typedef InfoGridCell = ({Widget child, bool wide});

class InfoGrid extends StatelessWidget {
  const InfoGrid({super.key, required this.cells});

  final List<InfoGridCell> cells;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final columns = max(
        1,
        ((box.maxWidth + infoCellGap) / (_leastCell + infoCellGap)).floor(),
      );
      final width = (box.maxWidth - infoCellGap * (columns - 1)) / columns;
      final lines = <List<InfoGridCell>>[];
      for (final cell in cells) {
        final last = lines.lastOrNull;
        final fits =
            last != null &&
            !cell.wide &&
            !last.first.wide &&
            last.length < columns;
        fits ? last.add(cell) : lines.add([cell]);
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: infoLineGap,
        children: [
          for (final line in lines)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: infoCellGap,
              children: [
                for (final cell in line)
                  SizedBox(
                    width: cell.wide ? box.maxWidth : width,
                    child: cell.child,
                  ),
              ],
            ),
        ],
      );
    },
  );
}

TextStyle infoValueStyle(Color color) =>
    words(15, 20, weight: 500, color: color);

class NamedFact extends StatelessWidget {
  const NamedFact({super.key, required this.name, required this.child});

  final String name;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(
        name,
        style: words(
          13,
          18,
          color: ShadTheme.of(context).colorScheme.mutedForeground,
        ),
      ),
      child,
    ],
  );
}
