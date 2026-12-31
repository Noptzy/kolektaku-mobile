import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../src/rust/dto/scene.dart';
import '../../widgets/poster.dart';
import '../../widgets/pressable.dart';
import 'scene_format.dart';

class SceneCandidateRow extends StatelessWidget {
  const SceneCandidateRow({
    super.key,
    required this.match,
    required this.onTap,
    this.best = false,
  });

  final SceneMatchDto match;
  final VoidCallback onTap;
  final bool best;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding:
          ScreenRoom.of(context).sides +
          const EdgeInsets.symmetric(vertical: Spacing.xs),
      child: Pressable(
        onTap: onTap,
        minSize: Sizes.touchTarget,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.card,
            borderRadius: Radii.cardShape,
            border: best ? Border.all(color: scheme.primary, width: 2) : null,
          ),
          child: Padding(
            padding: const EdgeInsets.all(Spacing.md),
            child: Row(
              spacing: Spacing.md,
              children: [
                SizedBox(
                  width: 120,
                  child: Poster(
                    url: match.previewImageUrl,
                    aspectRatio: 16 / 9,
                    radius: 16,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: Spacing.xs,
                    children: [
                      Text(
                        match.title ?? 'Judul belum diketahui',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.p.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(episodeMoment(match), style: theme.textTheme.muted),
                    ],
                  ),
                ),
                ShadBadge.secondary(
                  child: Text(similarityLabel(match.similarity)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
