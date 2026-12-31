import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/glass_tokens.dart';
import '../../../widgets/cover_image.dart';
import '../../../widgets/touch_feel.dart';

const _radius = 18.0;
const _playSize = 48.0;

class ShotTile extends StatelessWidget {
  const ShotTile({
    super.key,
    required this.url,
    required this.aspect,
    required this.label,
    required this.onTap,
    this.onBroken,
    this.playable = false,
  });

  final String? url;
  final double aspect;
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onBroken;
  final bool playable;

  Widget _art(BuildContext context) {
    final address = url;
    if (address == null) return const SizedBox.expand();
    return LayoutBuilder(
      builder: (context, box) => CachedNetworkImage(
        imageUrl: address,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        memCacheWidth: decodeWidth(
          box.maxWidth,
          MediaQuery.devicePixelRatioOf(context),
        ),
        filterQuality: FilterQuality.medium,
        fadeInDuration: imageFadeIn,
        fadeOutDuration: Duration.zero,
        errorListener: (_) => onBroken?.call(),
        errorWidget: (context, url, error) => const SizedBox.expand(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: onTap,
      label: label,
      builder: (context, {required pressed, required hovered}) => AnimatedScale(
        scale: pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 200),
        child: AspectRatio(
          aspectRatio: aspect,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_radius),
            child: ColoredBox(
              color: scheme.secondary,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _art(context),
                  if (playable)
                    Center(
                      child: Container(
                        width: _playSize,
                        height: _playSize,
                        decoration: BoxDecoration(
                          color: scheme.card.withValues(alpha: Glass.fill),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          AppIcons.play,
                          size: 24,
                          color: Color(0xFFFFFFFF),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
