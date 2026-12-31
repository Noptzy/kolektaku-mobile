import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/balanced_text.dart';
import '../../widgets/cover_image.dart';

const phoneFaceWidth = 128.0;
const wideFaceWidth = 224.0;
const _faceAspect = 4 / 5;
const _radius = 28.0;
const _logoGround = Color(0xFFF3F1EC);
const _logoInset = 0.14;

class ProfileFace extends StatelessWidget {
  const ProfileFace({
    super.key,
    required this.name,
    required this.imageUrl,
    this.isLogo = false,
  });

  final String name;
  final String? imageUrl;
  final bool isLogo;

  Widget _logo(String url, double width) => ColoredBox(
    color: _logoGround,
    child: Padding(
      padding: EdgeInsets.all(width * _logoInset),
      child: Image.network(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const SizedBox.expand(),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final address = imageUrl ?? '';
    final blank = ColoredBox(
      color: scheme.secondary,
      child: Center(
        child: Text(
          name.characters.firstOrNull ?? '',
          style: words(56, 64, weight: 650, color: scheme.mutedForeground),
        ),
      ),
    );
    final width = ScreenRoom.of(context).wide ? wideFaceWidth : phoneFaceWidth;
    return SizedBox(
      width: width,
      child: AspectRatio(
        aspectRatio: address.isEmpty || isLogo ? 1 : _faceAspect,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radius),
          child: address.isEmpty
              ? blank
              : isLogo
              ? _logo(address, width)
              : CoverImage(
                  url: address,
                  alignment: Alignment.topCenter,
                  sourceAspect: 2 / 3,
                  placeholder: blank,
                ),
        ),
      ),
    );
  }
}

class ProfileNames extends StatelessWidget {
  const ProfileNames({super.key, required this.name, required this.native});

  final String name;
  final String? native;

  @override
  Widget build(BuildContext context) {
    final ink = ShadTheme.of(context).colorScheme.foreground;
    final own = native ?? '';
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        Semantics(
          header: true,
          child: BalancedText(
            name,
            style: ScreenRoom.of(context).wide
                ? words(48, 52, weight: 750, spacing: -1.4, color: ink)
                : words(28, 32, weight: 750, spacing: -0.4, color: ink),
          ),
        ),
        if (own.isNotEmpty)
          Text(own, style: words(14, 20, color: ink.withValues(alpha: 0.86))),
      ],
    );
  }
}
