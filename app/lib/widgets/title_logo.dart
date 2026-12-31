import 'dart:math';
import 'dart:ui';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/providers/title_hue_provider.dart';
import 'cover_image.dart';

const _shade = Color(0x73000000);
const _white = Color(0xFFFFFFFF);
const _shadeBlur = 5.0;
const _shadeDrop = Offset(0, 2);

Size titleLogoSize({
  required double ratio,
  required double side,
  required double tall,
  required double room,
}) {
  final width = min(room, min(sqrt(ratio) * side, ratio * tall));
  return Size(width, width / ratio);
}

class LogoScale {
  const LogoScale(this.side, this.tall, {this.share = 1, this.widest});

  static const face = LogoScale(136, 104, share: 0.86);
  static const wideHero = LogoScale(190, 150, widest: 480);
  static const wideFace = LogoScale(190, 148, widest: 480);
  static const watch = LogoScale(104, 80, share: 0.86, widest: 412);

  final double side;
  final double tall;
  final double share;
  final double? widest;

  Size of(double ratio, double extent) => titleLogoSize(
    ratio: ratio,
    side: side,
    tall: tall,
    room: min(extent * share, widest ?? double.infinity),
  );
}

class TitleLogo extends ConsumerWidget {
  const TitleLogo({
    super.key,
    required this.title,
    required this.url,
    required this.ratio,
    required this.scale,
    required this.fallback,
    this.shaded = true,
  });

  final String title;
  final String? url;
  final double ratio;
  final LogoScale scale;
  final Widget fallback;
  final bool shaded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final address = url;
    if (address == null || address.isEmpty || ratio <= 0) return fallback;
    final dark = ref.watch(logoTooDarkProvider(address)).value ?? false;
    return LayoutBuilder(
      builder: (context, box) {
        final size = scale.of(ratio, box.maxWidth);
        return CachedNetworkImage(
          imageUrl: address,
          memCacheWidth: decodeWidth(
            size.width,
            MediaQuery.devicePixelRatioOf(context),
          ),
          fadeInDuration: imageFadeIn,
          fadeOutDuration: Duration.zero,
          placeholder: (context, url) => SizedBox.fromSize(size: size),
          errorWidget: (context, url, error) => fallback,
          imageBuilder: (context, image) => Semantics(
            header: true,
            label: title,
            child: _Drawn(image: image, size: size, dark: dark, shaded: shaded),
          ),
        );
      },
    );
  }
}

class _Drawn extends StatelessWidget {
  const _Drawn({
    required this.image,
    required this.size,
    required this.dark,
    required this.shaded,
  });

  final ImageProvider image;
  final Size size;
  final bool dark;
  final bool shaded;

  Widget _picture([Color? color]) => Image(
    image: image,
    width: size.width,
    height: size.height,
    fit: BoxFit.fill,
    filterQuality: FilterQuality.medium,
    color: color,
    colorBlendMode: color == null ? null : BlendMode.srcIn,
    excludeFromSemantics: true,
  );

  @override
  Widget build(BuildContext context) {
    if (dark) return _picture(_white);
    if (!shaded) return _picture();
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Transform.translate(
          offset: _shadeDrop,
          child: ImageFiltered(
            imageFilter: ImageFilter.blur(
              sigmaX: _shadeBlur,
              sigmaY: _shadeBlur,
              tileMode: TileMode.decal,
            ),
            child: _picture(_shade),
          ),
        ),
        _picture(),
      ],
    );
  }
}
