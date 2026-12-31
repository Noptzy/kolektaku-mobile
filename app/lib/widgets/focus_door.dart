import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/kolektaku_color_scheme.dart';

const _ringWidth = 3.0;
const _ringGap = 2.0;
const _ringCorner = 18.0;

class FocusDoor extends StatefulWidget {
  const FocusDoor({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<FocusDoor> createState() => _FocusDoorState();
}

class _FocusDoorState extends State<FocusDoor> {
  bool _ringed = false;

  @override
  Widget build(BuildContext context) {
    final tap = widget.onTap;
    return FocusableActionDetector(
      enabled: tap != null,
      mouseCursor: tap == null ? MouseCursor.defer : SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _ringed = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) => widget.onTap?.call(),
        ),
      },
      child: CustomPaint(
        foregroundPainter: _ringed
            ? FocusRing(ShadTheme.of(context).colorScheme.focus)
            : null,
        child: widget.child,
      ),
    );
  }
}

class FocusRing extends CustomPainter {
  const FocusRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final box = (Offset.zero & size).inflate(_ringGap + _ringWidth / 2);
    final corner = Radius.circular(
      (box.shortestSide / 2).clamp(0, _ringCorner),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(box, corner),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = _ringWidth,
    );
  }

  @override
  bool shouldRepaint(FocusRing old) => old.color != color;
}
