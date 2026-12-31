import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/loop_clock.dart';

const _lapTime = Duration(milliseconds: 2200);
const _fadeTime = Duration(milliseconds: 240);

class BusyRing extends StatefulWidget {
  const BusyRing({
    super.key,
    required this.busy,
    required this.radius,
    required this.child,
  });

  final bool busy;
  final double radius;
  final Widget child;

  @override
  State<BusyRing> createState() => _BusyRingState();
}

class _BusyRingState extends State<BusyRing>
    with SingleTickerProviderStateMixin {
  final LoopClock _lap = LoopClock(_lapTime, pace: 1);
  late final AnimationController _shown = AnimationController(
    vsync: this,
    duration: _fadeTime,
  )..addStatusListener(_rest);

  void _rest(AnimationStatus status) {
    if (status.isDismissed && mounted) _lap.follow(context, wanted: false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(BusyRing old) {
    super.didUpdateWidget(old);
    if (old.busy != widget.busy) _follow();
  }

  void _follow() {
    if (widget.busy) {
      _shown.forward();
      _lap.follow(context);
    } else {
      _shown.reverse();
    }
  }

  @override
  void dispose() {
    _lap.dispose();
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    key: widget.busy ? const Key('bar-busy') : null,
    foregroundPainter: BusyRingPainter(
      lap: _lap,
      shown: _shown,
      radius: widget.radius,
      color: ShadTheme.of(context).colorScheme.primary,
      still: MediaQuery.disableAnimationsOf(context),
    ),
    child: widget.child,
  );
}

const _width = 2.5;
const _tail = 0.34;
const _layers = 18;
const _layerLight = 0.17;
const _baseLight = 0.16;
const _stillLight = 0.7;

class BusyRingPainter extends CustomPainter {
  BusyRingPainter({
    required this.lap,
    required this.shown,
    required this.radius,
    required this.color,
    required this.still,
  }) : super(repaint: Listenable.merge([lap, shown]));

  final ValueListenable<double> lap;
  final Animation<double> shown;
  final double radius;
  final Color color;
  final bool still;

  Paint _ink(double light) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = _width
    ..color = color.withValues(alpha: color.a * light * shown.value);

  @override
  void paint(Canvas canvas, Size size) {
    if (shown.value == 0) return;
    final edge = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(_width / 2),
          Radius.circular(radius - _width / 2),
        ),
      );
    canvas.drawPath(edge, _ink(still ? _stillLight : _baseLight));
    if (still) return;
    final line = edge.computeMetrics().first;
    final head = lap.value * line.length;
    final ink = _ink(_layerLight)..strokeCap = StrokeCap.round;
    for (var layer = 1; layer <= _layers; layer++) {
      final share = layer / _layers;
      final from = head - line.length * _tail * share * share;
      if (from < 0) {
        canvas.drawPath(line.extractPath(from + line.length, line.length), ink);
      }
      canvas.drawPath(line.extractPath(math.max(from, 0), head), ink);
    }
  }

  @override
  bool shouldRepaint(BusyRingPainter old) =>
      old.color != color || old.radius != radius || old.still != still;
}
