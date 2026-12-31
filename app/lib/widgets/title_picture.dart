import 'dart:ui';

import 'package:flutter/widgets.dart';

import '../core/theme/fine_gradient.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'cover_image.dart';

const _softBlur = 24.0;
const _softScale = 1.15;
const _clear = Color(0x00000000);
const _solid = Color(0xFF000000);
const _edge = 0.5;

class TitlePicture extends StatelessWidget {
  const TitlePicture({
    super.key,
    required this.wide,
    required this.coverUrl,
    required this.wideUrl,
    this.waiting = false,
    this.coverBeside = false,
  });

  final bool wide;
  final String? coverUrl;
  final String? wideUrl;
  final bool waiting;
  final bool coverBeside;

  @override
  Widget build(BuildContext context) {
    if (!wide) return _picture(coverUrl, sourceAspect: Sizes.posterAspect);
    if (waiting) return const SizedBox.expand();
    final picture = wideUrl;
    if (picture != null && picture.isNotEmpty) return _picture(picture);
    if (!coverBeside) return _soft();
    return Stack(
      fit: StackFit.expand,
      children: [
        _soft(),
        _SideCover(child: _picture(coverUrl, sourceAspect: Sizes.posterAspect)),
      ],
    );
  }

  Widget _soft() => Transform.scale(
    scale: _softScale,
    child: ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: _softBlur, sigmaY: _softBlur),
      child: _picture(coverUrl),
    ),
  );

  Widget _picture(String? url, {double? sourceAspect}) => CoverImage(
    url: url,
    alignment: faceAlignment,
    sourceAspect: sourceAspect,
    placeholder: const SizedBox.expand(),
  );
}

class _SideCover extends StatelessWidget {
  const _SideCover({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerRight,
    child: AspectRatio(
      aspectRatio: Sizes.posterAspect,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (box) =>
            fineGradient([(0, _clear), (_edge, _solid)]).createShader(box),
        child: child,
      ),
    ),
  );
}
