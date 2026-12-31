import 'package:flutter/widgets.dart';

import 'pinch_touch.dart';

const _most = 3.0;
const _zoomedFrom = 1.08;

class SheetZoom extends StatefulWidget {
  const SheetZoom({
    super.key,
    required this.turns,
    required this.onZoomed,
    required this.child,
  });

  final int turns;
  final ValueChanged<bool> onZoomed;
  final Widget child;

  @override
  State<SheetZoom> createState() => _SheetZoomState();
}

class _SheetZoomState extends State<SheetZoom> {
  double _zoom = 1;
  Offset _pan = Offset.zero;

  @override
  void didUpdateWidget(SheetZoom old) {
    super.didUpdateWidget(old);
    if (old.turns != widget.turns) _reset();
  }

  void _reset() {
    _zoom = 1;
    _pan = Offset.zero;
  }

  Offset _inside(Offset pan, Size room) => Offset(
    pan.dx.clamp(room.width * (1 - _zoom), 0),
    pan.dy.clamp(room.height * (1 - _zoom), 0),
  );

  void _pinch(double ratio, Offset from, Offset to, Size room) => setState(() {
    final before = _zoom;
    _zoom = (before * ratio).clamp(1, _most);
    _pan = _inside(to - (from - _pan) * (_zoom / before), room);
  });

  void _slide(Offset by, Size room) {
    if (_zoom > 1) setState(() => _pan = _inside(_pan + by, room));
  }

  void _settle() {
    if (_zoom < _zoomedFrom) setState(_reset);
    widget.onZoomed(_zoom > 1);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.biggest;
        return PinchTouch(
          onStart: () => widget.onZoomed(true),
          onPinch: (ratio, from, to) => _pinch(ratio, from, to, room),
          onSlide: (by) => _slide(by, room),
          onEnd: _settle,
          child: ClipRect(
            child: Transform(
              transform: Matrix4.identity()
                ..translateByDouble(_pan.dx, _pan.dy, 0, 1)
                ..scaleByDouble(_zoom, _zoom, 1, 1),
              child: widget.child,
            ),
          ),
        );
      },
    );
  }
}
