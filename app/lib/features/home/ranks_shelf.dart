import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../core/theme/screen_room.dart';
import '../../widgets/shelf.dart';
import 'home_rows.dart';
import 'rank_tile.dart';

const _perColumn = 3;
const _phoneWidth = 330.0;
const _phoneShare = 0.86;
const _wideColumns = 3;
const _wideLeast = 320.0;

class RanksShelf extends StatelessWidget {
  const RanksShelf({super.key, required this.ranked, required this.onTap});

  final List<RankedCard> ranked;
  final ValueChanged<RankedCard> onTap;

  double _columnWidth(BuildContext context, ScreenRoom room) {
    final screen = MediaQuery.sizeOf(context).width;
    if (!room.wide) return math.min(_phoneWidth, screen * _phoneShare);
    final gaps = room.cardGap * (_wideColumns - 1);
    final left = screen - room.left - room.right - gaps;
    return math.max(_wideLeast, left / _wideColumns);
  }

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final width = _columnWidth(context, room);
    final row = rankTileHeight(MediaQuery.textScalerOf(context));
    return Shelf(
      title: 'Peringkat teratas',
      height: _perColumn * row + (_perColumn - 1) * rankTileGap,
      itemCount: (ranked.length / _perColumn).ceil(),
      itemBuilder: (context, column) {
        final start = column * _perColumn;
        final own = ranked.skip(start).take(_perColumn).toList();
        return SizedBox(
          width: width,
          child: Column(
            spacing: rankTileGap,
            children: [
              for (final (index, one) in own.indexed)
                RankTile(
                  place: start + index + 1,
                  kind: one.kind,
                  card: one.card,
                  index: index,
                  count: own.length,
                  onTap: () => onTap(one),
                ),
            ],
          ),
        );
      },
    );
  }
}
