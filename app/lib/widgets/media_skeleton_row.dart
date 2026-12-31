import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'media_card_skeleton.dart';
import 'poster_columns.dart';

class MediaSkeletonRow extends StatelessWidget {
  const MediaSkeletonRow({super.key, this.columns, this.animate = true});

  final int? columns;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    return Padding(
      padding: room.sides.copyWith(top: Spacing.lg, bottom: Spacing.xl),
      child: LayoutBuilder(
        builder: (context, box) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: room.cardGap,
          children: [
            for (var i = 0; i < _count(room, box.maxWidth); i++)
              Expanded(child: MediaCardSkeleton(animate: animate)),
          ],
        ),
      ),
    );
  }

  int _count(ScreenRoom room, double extent) =>
      columns ?? PosterColumns.of(room, extent).count;
}
