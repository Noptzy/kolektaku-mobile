import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import '../src/rust/dto/cards.dart';
import 'media_card.dart';
import 'media_card_height.dart';
import 'rail.dart';

class MediaRail extends StatelessWidget {
  const MediaRail({
    super.key,
    required this.title,
    required this.cards,
    this.onTap,
    this.progressOf,
    this.newOnly = false,
    this.unitLabel,
    this.cardWidth = Sizes.railPosterWidth,
    this.trailing,
    this.dimmedOf,
    this.dimmedTag,
  });

  final String title;
  final List<MediaCardDto> cards;
  final ValueChanged<MediaCardDto>? onTap;
  final double? Function(MediaCardDto card)? progressOf;
  final bool newOnly;
  final String? unitLabel;
  final double cardWidth;
  final Widget? trailing;
  final bool Function(MediaCardDto card)? dimmedOf;
  final String? dimmedTag;

  static double heightFor(double cardWidth, TextScaler scaler) =>
      mediaCardHeight(cardWidth, scaler);

  @override
  Widget build(BuildContext context) {
    return Rail(
      title: title,
      height: heightFor(cardWidth, MediaQuery.textScalerOf(context)),
      trailing: trailing,
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        final fresh = newOnly ? card.latestLabel : null;
        final dimmed = dimmedOf?.call(card) ?? false;
        return SizedBox(
          width: cardWidth,
          child: MediaCard(
            card: card,
            isNew: newOnly && fresh == null,
            dimmed: dimmed,
            tag: dimmed ? dimmedTag : fresh,
            tagDot: fresh != null,
            unitLabel: unitLabel,
            progress: progressOf?.call(card),
            onTap: onTap == null ? null : () => onTap!(card),
          ),
        );
      },
    );
  }
}
