import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/number_text.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../src/rust/dto/library.dart';
import '../../../src/rust/dto/sources.dart';
import '../../../widgets/menu_button.dart';
import '../../../widgets/shelf.dart';
import '../../home/resume_card.dart';
import '../episode_window.dart';
import 'jump_field.dart';
import 'number_tile.dart';

const _newest = -1;
const _tileGap = 6.0;
const _leastTile = 64.0;
const _tileHeight = 56.0;
const _menuShape = BorderRadius.horizontal(
  left: Radius.circular(22),
  right: Radius.circular(8),
);

class NumberBoard extends StatefulWidget {
  const NumberBoard({
    super.key,
    required this.units,
    required this.progress,
    required this.current,
    required this.onOpen,
    required this.sides,
    this.playingKey,
  });

  final List<UnitDto> units;
  final Map<double, ProgressDto> progress;
  final double? current;
  final ValueChanged<UnitDto> onOpen;
  final EdgeInsets sides;
  final Key? playingKey;

  @override
  State<NumberBoard> createState() => _NumberBoardState();
}

class _NumberBoardState extends State<NumberBoard> {
  late int _page = _pageOfCurrent();
  bool _wrong = false;

  @override
  void didUpdateWidget(NumberBoard old) {
    super.didUpdateWidget(old);
    if (old.current != widget.current) _page = _pageOfCurrent();
  }

  int _pageOfCurrent() {
    final current = widget.current;
    return current == null
        ? 0
        : windowIndexOf(widget.units, current, tilesPerPage);
  }

  List<UnitDto> _shown(List<UnitWindow> pages) {
    final units = widget.units;
    if (pages.isEmpty) return units;
    if (_page == _newest) {
      return units.reversed.take(tilesPerPage).toList();
    }
    final page = pages[_page.clamp(0, pages.length - 1)];
    return units.sublist(page.start, page.end);
  }

  void _jump(double? wanted) {
    final at = wanted == null ? null : indexOfNumber(widget.units, wanted);
    setState(() => _wrong = at == null);
    if (at != null) widget.onOpen(widget.units[at]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = windowsFor(widget.units.length, tilesPerPage);
    final shown = _shown(pages);
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: widget.sides.copyWith(bottom: 12),
            child: pages.isEmpty
                ? ShelfHead(title: '${widget.units.length} episode')
                : _head(context, pages),
          ),
        ),
        SliverPadding(
          padding: widget.sides,
          sliver: SliverGrid.builder(
            gridDelegate: const TileGrid(
              least: _leastTile,
              gap: _tileGap,
              height: _tileHeight,
            ),
            itemCount: shown.length,
            itemBuilder: (context, index) {
              final unit = shown[index];
              final current = unit.number == widget.current;
              return NumberTile(
                key: current ? widget.playingKey : null,
                number: unit.number,
                done: widget.progress[unit.number]?.completed ?? false,
                current: current,
                onTap: () => widget.onOpen(unit),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _head(BuildContext context, List<UnitWindow> pages) {
    final theme = ShadTheme.of(context);
    final units = widget.units;
    final said = _wrong
        ? 'Hanya ada ${unitText(units.first.number)}–'
              '${unitText(units.last.number)}'
        : '${groupedNumber(units.length)} episode';
    return Row(
      children: [
        Expanded(
          child: Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Episode',
                style: theme.textTheme.sectionTitle.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 3,
                  children: [
                    MenuButton<int>(
                      key: const Key('episode-ranges'),
                      label: 'Rentang episode',
                      shape: _menuShape,
                      selected: _page,
                      options: [
                        (_newest, 'Terbaru'),
                        for (final (index, page) in pages.indexed)
                          (index, page.label(units, joint: '–')),
                      ],
                      onPicked: (picked) => setState(() => _page = picked),
                    ),
                    JumpField(
                      key: const Key('episode-jump'),
                      label: 'Buka nomor episode',
                      wrong: _wrong,
                      onChanged: () {
                        if (_wrong) setState(() => _wrong = false);
                      },
                      onJump: _jump,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(
            said,
            key: const Key('episode-total'),
            style: words(
              12,
              16,
              weight: 500,
              spacing: 0.5,
              color: _wrong
                  ? theme.colorScheme.destructive
                  : theme.colorScheme.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}
