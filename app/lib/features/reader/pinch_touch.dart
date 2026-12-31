import 'dart:math' as math;

import 'package:flutter/widgets.dart';

typedef PinchStep = void Function(double ratio, Offset from, Offset to);

class PinchTouch extends StatefulWidget {
  const PinchTouch({
    super.key,
    required this.onStart,
    required this.onPinch,
    required this.onSlide,
    required this.onEnd,
    required this.child,
  });

  final VoidCallback onStart;
  final PinchStep onPinch;
  final ValueChanged<Offset> onSlide;
  final VoidCallback onEnd;
  final Widget child;

  @override
  State<PinchTouch> createState() => _PinchTouchState();
}

class _PinchTouchState extends State<PinchTouch> {
  final Map<int, Offset> _touches = {};

  bool get _pinching => _touches.length > 1;

  (double, Offset) _pair() {
    final [one, other, ...] = _touches.values.toList();
    return (math.max((one - other).distance, 1), (one + other) / 2);
  }

  void _down(PointerDownEvent event) {
    _touches[event.pointer] = event.localPosition;
    if (_touches.length == 2) widget.onStart();
  }

  void _move(PointerMoveEvent event) {
    final before = _touches[event.pointer];
    if (before == null) return;
    if (!_pinching) {
      _touches[event.pointer] = event.localPosition;
      return widget.onSlide(event.localPosition - before);
    }
    final (apart, from) = _pair();
    _touches[event.pointer] = event.localPosition;
    final (now, to) = _pair();
    widget.onPinch(now / apart, from, to);
  }

  void _up(PointerEvent event) {
    final wasPinching = _pinching;
    _touches.remove(event.pointer);
    if (wasPinching && !_pinching) widget.onEnd();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.opaque,
    onPointerDown: _down,
    onPointerMove: _move,
    onPointerUp: _up,
    onPointerCancel: _up,
    child: widget.child,
  );
}
