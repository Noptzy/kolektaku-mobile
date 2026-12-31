import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../src/rust/dto/cards.dart';
import 'limited_data_label.dart';
import 'media_card_height.dart';
import 'media_meta.dart';
import 'new_badge.dart';
import 'poster.dart';
import 'pressable.dart';
import 'remove_dot.dart';
import 'score_badge.dart';
import 'tag_badge.dart';

const dimmedOpacity = 0.4;
const _wordInset = EdgeInsets.symmetric(horizontal: 2);
const _corner = scoreBadgeInset;

class MediaCard extends StatelessWidget {
  const MediaCard({
    super.key,
    required this.card,
    this.onTap,
    this.progress,
    this.isNew = false,
    this.unitLabel,
    this.tag,
    this.tagDot = false,
    this.onHold,
    this.onRemove,
    this.dimmed = false,
  });

  final MediaCardDto card;
  final VoidCallback? onTap;
  final double? progress;
  final bool isNew;
  final String? unitLabel;
  final String? tag;
  final bool tagDot;
  final VoidCallback? onHold;
  final VoidCallback? onRemove;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final meta = mediaMeta(card, unitLabel: unitLabel);
    return Pressable(
      onTap: onTap,
      onHold: onHold,
      child: _dim(
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Poster(url: card.coverUrl, overlays: _overlays()),
            const SizedBox(height: Spacing.sm),
            Padding(
              padding: _wordInset,
              child: Text(
                card.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.cardTitle.copyWith(
                  color: theme.colorScheme.foreground,
                ),
              ),
            ),
            if (card.limited || meta.isNotEmpty) ...[
              const SizedBox(height: mediaCardMetaGap),
              Padding(
                padding: _wordInset,
                child: card.limited
                    ? const LimitedDataLabel()
                    : Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.cardMeta.copyWith(
                          color: theme.colorScheme.mutedForeground,
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dim(Widget child) =>
      dimmed ? Opacity(opacity: dimmedOpacity, child: child) : child;

  List<Widget> _overlays() {
    final fraction = progress;
    final score = card.score;
    return [
      if (score != null)
        Positioned(
          left: _corner,
          bottom: _corner,
          child: ScoreBadge(score: score),
        ),
      if (isNew)
        const Positioned(top: _corner, left: _corner, child: NewBadge()),
      if (tag != null)
        Positioned(
          top: _corner,
          left: _corner,
          right: _corner,
          child: TagBadge(label: tag!, dot: tagDot),
        ),
      if (onRemove != null)
        Positioned(
          top: 2,
          right: 2,
          child: RemoveDot(key: const Key('remove-card'), onTap: onRemove!),
        ),
      if (fraction != null)
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ShadProgress(
            value: fraction.clamp(0.0, 1.0),
            minHeight: 3,
            borderRadius: BorderRadius.zero,
            innerBorderRadius: BorderRadius.zero,
          ),
        ),
    ];
  }
}
