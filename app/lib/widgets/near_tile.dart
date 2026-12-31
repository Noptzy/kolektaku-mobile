import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import 'cover_image.dart';
import 'score_badge.dart';
import 'touch_feel.dart';
import 'wide_art.dart';

const _artWidth = 148.0;
const _groupRadius = 24.0;
const _joint = 6.0;

typedef NearTitle = ({
  String title,
  String? pictureUrl,
  String facts,
  double? score,
  VoidCallback? onTap,
});

class NearList extends StatelessWidget {
  const NearList({super.key, required this.titles, this.tint = 1});

  final List<NearTitle> titles;
  final double tint;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(_groupRadius),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 2,
      children: [for (final one in titles) NearTile(one: one, tint: tint)],
    ),
  );
}

class NearTile extends StatelessWidget {
  const NearTile({super.key, required this.one, this.tint = 1});

  final NearTitle one;
  final double tint;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: one.onTap,
      builder: (context, {required pressed, required hovered}) => Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
        decoration: BoxDecoration(
          color: hovered
              ? scheme.secondary
              : scheme.card.withValues(alpha: tint),
          borderRadius: BorderRadius.circular(_joint),
        ),
        child: Row(
          spacing: 14,
          children: [
            SizedBox(
              width: _artWidth,
              child: AspectRatio(
                aspectRatio: wideAspect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CoverImage(
                    url: one.pictureUrl,
                    alignment: const Alignment(0, -0.5),
                    placeholder: ColoredBox(color: scheme.secondary),
                  ),
                ),
              ),
            ),
            Expanded(child: _words(scheme)),
          ],
        ),
      ),
    );
  }

  Widget _words(ShadColorScheme scheme) {
    final score = one.score ?? 0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 2,
      children: [
        Text(
          one.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: words(
            15,
            19,
            weight: 500,
            spacing: 0.15,
            color: scheme.foreground,
          ),
        ),
        if (one.facts.isNotEmpty)
          Text(
            one.facts,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: words(13, 18, color: scheme.mutedForeground),
          ),
        if (score > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              Icon(AppIcons.star, size: 16, color: scheme.score),
              Text(
                scoreText(score),
                style: words(13, 18, even: true, color: scheme.foreground),
              ),
            ],
          ),
      ],
    );
  }
}
