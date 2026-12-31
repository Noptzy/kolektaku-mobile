import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/library.dart';
import '../detail/units/unit_shape.dart';
import 'history_logic.dart';
import 'history_swipe.dart';
import 'history_tile.dart';

class HistoryGrid extends StatelessWidget {
  const HistoryGrid({
    super.key,
    required this.items,
    required this.needsNetwork,
    required this.onOpen,
    required this.onRemove,
  });

  final List<ProgressDto> items;
  final bool Function(ProgressDto item) needsNetwork;
  final ValueChanged<ProgressDto> onOpen;
  final ValueChanged<ProgressDto> onRemove;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final height = historyTileHeight(MediaQuery.textScalerOf(context));
    return SliverPadding(
      padding: room.sides,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final shape = UnitShape.of(
            room: constraints.crossAxisExtent,
            wide: room.wide,
            isBook: false,
          );
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: shape.columns,
              mainAxisSpacing: shape.gap,
              crossAxisSpacing: shape.gap,
              mainAxisExtent: height,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) =>
                  _tile(items[index], shape.cornersOf(index, items.length)),
              childCount: items.length,
            ),
          );
        },
      ),
    );
  }

  Widget _tile(ProgressDto item, BorderRadius corners) {
    final id = historyKey(item);
    return HistorySwipe(
      key: ValueKey(id),
      id: id,
      corners: corners,
      onRemoved: () => onRemove(item),
      child: HistoryTile(
        key: Key('history-row-$id'),
        progress: item,
        corners: corners,
        dimmed: needsNetwork(item),
        onTap: () => onOpen(item),
        onRemove: () => onRemove(item),
      ),
    );
  }
}
