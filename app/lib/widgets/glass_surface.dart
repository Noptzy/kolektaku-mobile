import 'dart:ui' show ColorFilter, ImageFilter;

import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import 'glass_budget.dart';
import 'glass_choice.dart';
import 'glass_edge.dart';
import 'glass_shadow.dart';

const _red = 0.213 * (1 - Glass.saturate);
const _green = 0.715 * (1 - Glass.saturate);
const _blue = 0.072 * (1 - Glass.saturate);
const _vivid = ColorFilter.matrix([
  (_red + Glass.saturate) * Glass.dim,
  _green * Glass.dim,
  _blue * Glass.dim,
  0,
  0,
  _red * Glass.dim,
  (_green + Glass.saturate) * Glass.dim,
  _blue * Glass.dim,
  0,
  0,
  _red * Glass.dim,
  _green * Glass.dim,
  (_blue + Glass.saturate) * Glass.dim,
  0,
  0,
  0,
  0,
  0,
  1,
  0,
]);

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.radius,
    required this.child,
    this.fill = Glass.fill,
  });

  final BorderRadius radius;
  final double fill;
  final Widget child;

  bool _blurred(BuildContext context) {
    if (MediaQuery.highContrastOf(context)) return false;
    if (!GlassChoice.of(context)) return false;
    return !GlassBudgetScope.trippedOf(context);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    if (!_blurred(context)) {
      return GlassShadow(
        radius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.popover,
            borderRadius: radius,
          ),
          child: child,
        ),
      );
    }
    return GlassShadow(
      radius: radius,
      child: CustomPaint(
        foregroundPainter: GlassEdgePainter(radius),
        child: ClipRRect(
          borderRadius: radius,
          child: BackdropFilter(
            filter: ImageFilter.compose(
              outer: _vivid,
              inner: ImageFilter.blur(
                sigmaX: Glass.blurSigma,
                sigmaY: Glass.blurSigma,
              ),
            ),
            child: ColoredBox(
              color: scheme.card.withValues(alpha: fill),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
