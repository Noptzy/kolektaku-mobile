import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/poster.dart';
import '../../widgets/pressable.dart';
import '../../widgets/season_carousel/season_slide.dart';

export '../../widgets/season_carousel/season_slide.dart' show SeasonOption;

String seasonFacts(int? year, int? episodes) => [
  if (year != null) '$year',
  if (episodes != null && episodes > 0) '$episodes eps',
].join(' · ');

const _posterWidth = 44.0;
const _mostWords = 156.0;

class SeasonCard<T> extends StatelessWidget {
  const SeasonCard({
    super.key,
    required this.option,
    required this.selected,
    required this.onTap,
  });

  final SeasonOption<T> option;
  final bool selected;
  final VoidCallback onTap;

  Widget _words(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    final strong = selected ? scheme.primaryForeground : scheme.foreground;
    final quiet = selected
        ? scheme.primaryForeground.withValues(alpha: 0.75)
        : scheme.mutedForeground;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _mostWords),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: Spacing.xs,
        children: [
          AnimatedDefaultTextStyle(
            duration: Motion.regular,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.cardTitle.copyWith(
              fontSize: 14,
              color: strong,
            ),
            child: Text(option.label),
          ),
          if (option.detail.isNotEmpty)
            AnimatedDefaultTextStyle(
              duration: Motion.regular,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.cardMeta.copyWith(color: quiet),
              child: Text(option.detail),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Pressable(
      key: Key('season-${option.value}'),
      onTap: onTap,
      selected: selected,
      label: '${option.label}, ${option.detail}',
      minSize: Sizes.touchTarget,
      child: Padding(
        padding: const EdgeInsets.all(Spacing.sm),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: Spacing.md,
          children: [
            SizedBox(
              width: _posterWidth,
              child: Poster(
                url: option.posterUrl,
                radius: Radii.card - Spacing.sm,
              ),
            ),
            _words(context),
            const SizedBox(width: Spacing.xs),
          ],
        ),
      ),
    );
  }
}
