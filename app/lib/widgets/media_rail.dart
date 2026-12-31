import 'package:flutter/widgets.dart';

import '../core/theme/screen_room.dart';
import '../src/rust/dto/cards.dart';
import 'media_card.dart';
import 'media_card_height.dart';
import 'shelf.dart';

class MediaRail extends StatelessWidget {
  const MediaRail({
    super.key,
    required this.title,
    required this.cards,
    this.onTap,
    this.progressOf,
    this.newOnly = false,
    this.unitLabel,
    this.cardWidth,
    this.trailing,
    this.onAll,
    this.dimmedOf,
    this.dimmedTag,
  });

  final String title;
  final List<MediaCardDto> cards;
  final ValueChanged<MediaCardDto>? onTap;
  final double? Function(MediaCardDto card)? progressOf;
  final bool newOnly;
  final String? unitLabel;
  final double? cardWidth;
  final Widget? trailing;
  final VoidCallback? onAll;
  final bool Function(MediaCardDto card)? dimmedOf;
  final String? dimmedTag;

  static double heightFor(double cardWidth, TextScaler scaler) =>
      mediaCardHeight(cardWidth, scaler);

  @override
  Widget build(BuildContext context) {
    final width = cardWidth ?? ScreenRoom.of(context).posterWidth;
    return Shelf(
      title: title,
      height: heightFor(width, MediaQuery.textScalerOf(context)),
      tools: [?trailing],
      onAll: onAll,
      itemCount: cards.length,
      itemBuilder: (context, index) {
        final card = cards[index];
        final fresh = newOnly ? card.latestLabel : null;
        final dimmed = dimmedOf?.call(card) ?? false;
        return SizedBox(
          width: width,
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
