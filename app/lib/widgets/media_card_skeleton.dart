import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'skeleton.dart';

class MediaCardSkeleton extends StatelessWidget {
  const MediaCardSkeleton({super.key, this.animate = true});

  final bool animate;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: Sizes.posterAspect,
          child: Skeleton(animate: animate),
        ),
        const SizedBox(height: Spacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Skeleton(height: 14, radius: 7, animate: animate),
              Skeleton(width: 56, height: 12, radius: 6, animate: animate),
            ],
          ),
        ),
      ],
    );
  }
}
