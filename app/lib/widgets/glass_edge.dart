import 'package:flutter/widgets.dart';

import '../core/theme/glass_tokens.dart';

class GlassEdgePainter extends CustomPainter {
  const GlassEdgePainter(this.radius);

  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = radius.toRRect(Offset.zero & size);
    canvas
      ..drawDRRect(outer, outer.deflate(1), Paint()..color = Glass.ring)
      ..save()
      ..clipRRect(outer)
      ..drawPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect((Offset.zero & size).inflate(4))
          ..addRRect(outer.shift(const Offset(0, 1))),
        Paint()..color = Glass.top,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(GlassEdgePainter old) => old.radius != radius;
}
