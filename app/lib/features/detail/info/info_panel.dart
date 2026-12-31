import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../src/rust/dto/links.dart';
import '../../../widgets/section_box.dart';
import '../folk/folk.dart';
import '../folk/folk_tile.dart';
import '../link_style.dart';
import 'info_cell.dart';
import 'info_grid.dart';
import 'info_rows.dart';
import 'link_chips.dart';

const _fewestRows = 3;
const _mostMakers = 4;
const _leastMaker = 280.0;

class InfoPanel extends StatelessWidget {
  const InfoPanel({
    super.key,
    required this.rows,
    required this.beside,
    this.makers = const [],
    this.links = const [],
    this.doorOf,
    this.onLink,
  });

  final List<InfoRow> rows;
  final List<Folk> makers;
  final List<ExternalLinkDto> links;
  final bool beside;
  final InfoDoor? doorOf;
  final ValueChanged<String>? onLink;

  static bool worthShowing(List<InfoRow> rows, List<Folk> makers) =>
      rows.length >= _fewestRows || makers.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final shown = shownLinks(links);
    return Container(
      padding: beside
          ? const EdgeInsets.all(22)
          : const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: scheme.low,
        borderRadius: BorderRadius.circular(beside ? 28 : 24),
      ),
      child: SectionBox(
        title: 'Info',
        sides: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            if (rows.isNotEmpty) _cells(),
            if (makers.isNotEmpty) _makers(scheme),
            if (shown.isNotEmpty) LinkChips(links: shown, onLink: onLink),
          ],
        ),
      ),
    );
  }

  Widget _cells() => InfoGrid(
    cells: [
      for (final row in rows)
        (child: InfoCell(row: row, doorOf: doorOf), wide: row.wide),
    ],
  );

  Widget _makers(ShadColorScheme scheme) => Container(
    padding: const EdgeInsets.only(top: 8),
    decoration: BoxDecoration(
      border: Border(top: BorderSide(color: scheme.border)),
    ),
    child: LayoutBuilder(
      builder: (context, box) {
        final columns = max(
          1,
          ((box.maxWidth + infoCellGap) / (_leastMaker + infoCellGap)).floor(),
        );
        final width = (box.maxWidth - infoCellGap * (columns - 1)) / columns;
        return Wrap(
          spacing: infoCellGap,
          children: [
            for (final maker in makers.take(_mostMakers))
              SizedBox(
                width: width,
                child: FolkTile(one: maker, bare: true),
              ),
          ],
        );
      },
    ),
  );
}
