import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/labels.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_color_scheme.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/title_kind.dart';
import '../../src/rust/dto/cards.dart';
import '../../widgets/cover_image.dart';
import '../../widgets/poster.dart';
import '../../widgets/score_badge.dart';
import '../../widgets/touch_feel.dart';

const rankTileGap = 2.0;
const _artWidth = 54.0;
const _artHeight = 72.0;
const _inset = 8.0;
const _lineGap = 4.0;

double rankTileHeight(TextScaler scaler) {
  final lines = scaler.scale(24) + 2 * scaler.scale(20) + 2 * _lineGap;
  return math.max(_artHeight, lines.ceilToDouble()) + 2 * _inset;
}

String rankFacts(TitleKind kind, MediaCardDto card) => [
  if (card.year case final year?) '$year',
  formatLabel(card.format) ?? titleKindLabel(kind),
].join(' · ');

class RankTile extends StatelessWidget {
  const RankTile({
    super.key,
    required this.place,
    required this.kind,
    required this.card,
    required this.index,
    required this.count,
    required this.onTap,
  });

  final int place;
  final TitleKind kind;
  final MediaCardDto card;
  final int index;
  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) => Container(
        height: rankTileHeight(MediaQuery.textScalerOf(context)),
        padding: const EdgeInsets.fromLTRB(_inset, _inset, 16, _inset),
        decoration: BoxDecoration(
          color: pressed || hovered ? scheme.secondary : scheme.card,
          borderRadius: Radii.stacked(index, count),
        ),
        child: Row(
          spacing: 12,
          children: [
            SizedBox(
              width: 34,
              child: Text(
                '$place',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.visible,
                softWrap: false,
                style: theme.textTheme.rank.copyWith(color: scheme.primary),
              ),
            ),
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.small),
              child: SizedBox(
                width: _artWidth,
                height: _artHeight,
                child: CoverImage(
                  url: card.coverUrl,
                  placeholder: const PosterPlaceholder(),
                ),
              ),
            ),
            Expanded(
              child: _Words(kind: kind, card: card),
            ),
          ],
        ),
      ),
    );
  }
}

class _Words extends StatelessWidget {
  const _Words({required this.kind, required this.card});

  final TitleKind kind;
  final MediaCardDto card;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: _lineGap,
      children: [
        Text(
          card.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          strutStyle: StrutStyle.fromTextStyle(
            theme.textTheme.titleMedium,
            forceStrutHeight: true,
          ),
          style: theme.textTheme.titleMedium.copyWith(color: scheme.foreground),
        ),
        Text(
          rankFacts(kind, card),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.body.copyWith(color: scheme.mutedForeground),
        ),
        Row(
          spacing: 4,
          children: [
            Icon(AppIcons.star, size: 16, color: scheme.score),
            Text(
              scoreText(card.score ?? 0),
              style: words(14, 20, even: true, color: scheme.foreground),
            ),
          ],
        ),
      ],
    );
  }
}
