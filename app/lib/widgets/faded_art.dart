import 'package:flutter/widgets.dart';

import '../core/theme/fine_gradient.dart';

const _solid = Color(0xFF000000);
const _clear = Color(0x00000000);
const _trim = 2.0;

class FadedArt extends StatelessWidget {
  const FadedArt({
    super.key,
    required this.from,
    required this.to,
    required this.child,
  });

  final double from;
  final double to;
  final Widget child;

  @override
  Widget build(BuildContext context) => ShaderMask(
    blendMode: BlendMode.dstIn,
    shaderCallback: (box) => fineGradient(
      [(from, _solid), (to, _clear)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(box),
    child: ClipRect(clipper: const _BottomTrim(), child: child),
  );
}

class _BottomTrim extends CustomClipper<Rect> {
  const _BottomTrim();

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, 0, size.width, size.height - _trim);

  @override
  bool shouldReclip(_BottomTrim old) => false;
}
