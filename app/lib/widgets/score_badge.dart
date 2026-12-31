import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';

const scoreBadgeInset = 7.0;
const _height = 22.0;
const _starSize = 14.0;

String scoreText(double score) => score.toStringAsFixed(1);

class ScoreBadge extends StatelessWidget {
  const ScoreBadge({super.key, required this.score});

  final double score;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Semantics(
      label: 'Skor ${scoreText(score)}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(minHeight: _height),
        padding: const EdgeInsets.only(left: 5, right: 7),
        decoration: BoxDecoration(
          color: scheme.scrim,
          borderRadius: Radii.chipShape,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 3,
          children: [
            Icon(AppIcons.star, size: _starSize, color: scheme.score),
            Text(
              scoreText(score),
              maxLines: 1,
              style: theme.textTheme.badge.copyWith(
                color: scheme.destructiveForeground,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
