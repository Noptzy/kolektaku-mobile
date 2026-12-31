import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'cover_image.dart';
import 'poster.dart';
import 'score_badge.dart';

const wideAspect = 16 / 9;
const _radius = 16.0;
const _hoverScale = 1.04;
const _pressScale = 0.98;
const _hoverLength = Duration(milliseconds: 400);

class WideArt extends StatelessWidget {
  const WideArt({
    super.key,
    required this.wideUrl,
    required this.coverUrl,
    this.score,
    this.pressed = false,
    this.hovered = false,
    this.mark,
  });

  final String? wideUrl;
  final String? coverUrl;
  final double? score;
  final bool pressed;
  final bool hovered;
  final Widget? mark;

  @override
  Widget build(BuildContext context) {
    final value = score;
    final own = mark;
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: pressed ? _pressScale : 1,
      duration: still ? Duration.zero : Motion.quick,
      child: AspectRatio(
        aspectRatio: wideAspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedScale(
                scale: hovered ? _hoverScale : 1,
                duration: still ? Duration.zero : _hoverLength,
                curve: Curves.easeOutCubic,
                child: CoverImage(
                  url: wideUrl ?? coverUrl,
                  alignment: wideUrl == null ? faceAlignment : Alignment.center,
                  placeholder: const PosterPlaceholder(),
                ),
              ),
              if (value != null)
                Positioned(
                  left: scoreBadgeInset,
                  bottom: scoreBadgeInset,
                  child: ScoreBadge(score: value),
                ),
              if (own != null) Positioned(right: 8, bottom: 8, child: own),
            ],
          ),
        ),
      ),
    );
  }
}
