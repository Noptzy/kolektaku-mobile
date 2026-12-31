import 'dart:ui' show ColorFilter, ImageFilter;

import 'package:flutter/widgets.dart';

import '../../../widgets/glass_budget.dart';
import '../../../widgets/glass_choice.dart';
import '../../../widgets/glass_edge.dart';

const _tint = Color(0x6B141418);
const _solid = Color(0xC7141418);
const _blur = 16.0;
const _vividness = 1.5;
const _red = 0.213 * (1 - _vividness);
const _green = 0.715 * (1 - _vividness);
const _blue = 0.072 * (1 - _vividness);
const _vivid = ColorFilter.matrix([
  _red + _vividness,
  _green,
  _blue,
  0,
  0,
  _red,
  _green + _vividness,
  _blue,
  0,
  0,
  _red,
  _green,
  _blue + _vividness,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

class PlayerGlass extends StatelessWidget {
  const PlayerGlass({super.key, required this.radius, required this.child});

  final double radius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final blurred =
        !MediaQuery.highContrastOf(context) &&
        GlassChoice.of(context) &&
        !GlassBudgetScope.trippedOf(context);
    return CustomPaint(
      foregroundPainter: GlassEdgePainter(shape),
      child: ClipRRect(
        borderRadius: shape,
        child: blurred
            ? BackdropFilter.grouped(
                filter: ImageFilter.compose(
                  outer: _vivid,
                  inner: ImageFilter.blur(sigmaX: _blur, sigmaY: _blur),
                ),
                child: ColoredBox(color: _tint, child: child),
              )
            : ColoredBox(color: _solid, child: child),
      ),
    );
  }
}
