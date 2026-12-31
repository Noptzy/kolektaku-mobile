import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'cover_image.dart';

export 'cover_image.dart' show decodeWidth, imageFadeIn;

class Poster extends StatelessWidget {
  const Poster({
    super.key,
    required this.url,
    this.aspectRatio = Sizes.posterAspect,
    this.radius = Radii.poster,
    this.overlays = const [],
    this.placeholder = const PosterPlaceholder(),
  });

  final String? url;
  final double aspectRatio;
  final double radius;
  final List<Widget> overlays;
  final Widget placeholder;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: aspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CoverImage(url: url, placeholder: placeholder),
            ...overlays,
          ],
        ),
      ),
    );
  }
}

class PosterPlaceholder extends StatelessWidget {
  const PosterPlaceholder({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return SizedBox.expand(child: ColoredBox(color: scheme.secondary));
  }
}
