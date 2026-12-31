import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import 'scene_notifier.dart';

const _tiltRadians = 0.14;
const _frameAspect = 16 / 9;

class ExampleCard extends StatelessWidget {
  const ExampleCard({
    super.key,
    required this.good,
    required this.caption,
    required this.hint,
    required this.picture,
  });

  final bool good;
  final String caption;
  final String hint;
  final Widget picture;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final verdict = good ? scheme.score : scheme.destructive;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: Radii.cardShape,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Spacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: Spacing.sm,
          children: [
            AspectRatio(
              aspectRatio: _frameAspect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radii.poster),
                child: ColoredBox(color: scheme.secondary, child: picture),
              ),
            ),
            Row(
              spacing: Spacing.xs,
              children: [
                Icon(
                  good ? LucideIcons.circleCheck : LucideIcons.circleX,
                  size: 16,
                  color: verdict,
                ),
                Expanded(
                  child: Text(
                    caption,
                    style: theme.textTheme.cardTitle.copyWith(color: verdict),
                  ),
                ),
              ],
            ),
            Text(
              hint,
              style: theme.textTheme.cardMeta.copyWith(
                color: scheme.mutedForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SampleFrame extends StatelessWidget {
  const SampleFrame({super.key});

  @override
  Widget build(BuildContext context) =>
      Image.asset(sampleScenePath, fit: BoxFit.cover);
}

class TiltedFrame extends StatelessWidget {
  const TiltedFrame({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Transform.rotate(
      angle: _tiltRadians,
      child: const FractionallySizedBox(
        widthFactor: 0.72,
        child: SampleFrame(),
      ),
    ),
  );
}

class DrawnFrame extends StatelessWidget {
  const DrawnFrame({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Icon(
      LucideIcons.pencilLine,
      size: 36,
      color: ShadTheme.of(context).colorScheme.mutedForeground,
    ),
  );
}
