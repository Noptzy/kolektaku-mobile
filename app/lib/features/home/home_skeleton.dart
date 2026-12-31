import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/media_card_skeleton.dart';
import '../../widgets/media_rail.dart';
import '../../widgets/skeleton.dart';
import 'hero/hero_frame.dart';

const _rowCount = 2;
const _cardCount = 9;

class HomeSkeleton extends StatelessWidget {
  const HomeSkeleton({super.key, this.animate = true});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HeroFrame(
          art: Skeleton(radius: 0, animate: animate),
          panel: _words(room),
        ),
        const SizedBox(height: Spacing.xxl),
        for (var row = 0; row < _rowCount; row++)
          Padding(
            padding: EdgeInsets.only(bottom: room.sectionGap),
            child: _row(context, room),
          ),
      ],
    );
  }

  Widget _words(ScreenRoom room) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      if (!room.wide) const SizedBox(height: 74),
      Skeleton(width: 160, height: 12, radius: 6, animate: animate),
      const SizedBox(height: 10),
      Skeleton(width: 240, height: 48, radius: 14, animate: animate),
      const SizedBox(height: 14),
      Skeleton(width: 180, height: 14, radius: 7, animate: animate),
      const SizedBox(height: 18),
      Skeleton(
        width: room.wide ? 320 : double.infinity,
        height: 54,
        radius: 27,
        animate: animate,
      ),
    ],
  );

  Widget _row(BuildContext context, ScreenRoom room) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: Spacing.md,
    children: [
      Padding(
        padding: room.sides.copyWith(top: 6, bottom: 6),
        child: Skeleton(width: 170, height: 28, radius: 10, animate: animate),
      ),
      SizedBox(
        height: MediaRail.heightFor(
          room.posterWidth,
          MediaQuery.textScalerOf(context),
        ),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          padding: room.sides,
          itemCount: _cardCount,
          separatorBuilder: (_, _) => SizedBox(width: room.cardGap),
          itemBuilder: (_, _) => SizedBox(
            width: room.posterWidth,
            child: MediaCardSkeleton(animate: animate),
          ),
        ),
      ),
    ],
  );
}
