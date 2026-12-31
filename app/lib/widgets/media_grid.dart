import 'package:flutter/widgets.dart';

import '../core/theme/screen_room.dart';
import '../src/rust/dto/cards.dart';
import 'media_card.dart';
import 'media_card_height.dart';
import 'media_card_skeleton.dart';
import 'poster_columns.dart';

class _Frame extends StatelessWidget {
  const _Frame({required this.count, required this.builder});

  final int count;
  final IndexedWidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return SliverPadding(
      padding: room.sides,
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          final columns = PosterColumns.of(room, constraints.crossAxisExtent);
          return SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns.count,
              mainAxisSpacing: columns.lineGap,
              crossAxisSpacing: columns.gap,
              mainAxisExtent: mediaCardHeight(columns.width, scaler),
            ),
            delegate: SliverChildBuilderDelegate(builder, childCount: count),
          );
        },
      ),
    );
  }
}

class MediaGridSliver extends StatelessWidget {
  const MediaGridSliver({
    super.key,
    required this.cards,
    this.onTap,
    this.unitLabel,
    this.progressOf,
    this.tagOf,
    this.onHold,
    this.dimmedOf,
  });

  final String? Function(MediaCardDto card)? tagOf;
  final bool Function(MediaCardDto card)? dimmedOf;
  final ValueChanged<MediaCardDto>? onHold;
  final List<MediaCardDto> cards;
  final ValueChanged<MediaCardDto>? onTap;
  final String? unitLabel;
  final double? Function(MediaCardDto card)? progressOf;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      count: cards.length,
      builder: (context, index) {
        final card = cards[index];
        return MediaCard(
          card: card,
          unitLabel: unitLabel,
          progress: progressOf?.call(card),
          tag: tagOf?.call(card),
          dimmed: dimmedOf?.call(card) ?? false,
          onHold: onHold == null ? null : () => onHold!(card),
          onTap: onTap == null ? null : () => onTap!(card),
        );
      },
    );
  }
}

class MediaGridSkeletonSliver extends StatelessWidget {
  const MediaGridSkeletonSliver({super.key, this.count = 9});

  final int count;

  @override
  Widget build(BuildContext context) {
    return _Frame(
      count: count,
      builder: (context, index) => const MediaCardSkeleton(),
    );
  }
}
