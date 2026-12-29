import 'package:flutter/widgets.dart';

import 'squash_motion.dart';

class SquashLook {
  const SquashLook({
    required this.color,
    this.radius = 999,
    this.ring,
    this.rest,
    this.restRing,
    this.underline,
  });

  final Color color;
  final double radius;
  final Color? ring;
  final Color? rest;
  final Color? restRing;
  final double? underline;
}

class SquashPlace {
  Rect? from;
  Rect? shown;
}

class SquashPainter extends CustomPainter {
  SquashPainter({
    required this.canvasKey,
    required this.marks,
    required this.selected,
    required this.look,
    required this.place,
    required this.motion,
  }) : super(repaint: motion);

  final GlobalKey canvasKey;
  final List<GlobalKey> marks;
  final int selected;
  final SquashLook look;
  final SquashPlace place;
  final Animation<double> motion;

  Rect? _rectOf(GlobalKey mark) {
    final area = canvasKey.currentContext?.findRenderObject();
    final box = mark.currentContext?.findRenderObject();
    if (area is! RenderBox || box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero, ancestor: area) & box.size;
  }

  void _pill(Canvas canvas, Rect rect, Color? fill, Color? ring) {
    final shape = RRect.fromRectAndRadius(
      rect,
      Radius.circular(look.radius.clamp(0, rect.shortestSide / 2)),
    );
    if (fill != null) canvas.drawRRect(shape, Paint()..color = fill);
    if (ring == null) return;
    canvas.drawRRect(
      shape.deflate(0.5),
      Paint()
        ..color = ring
        ..style = PaintingStyle.stroke,
    );
  }

  Rect _lined(Rect rect) {
    final thickness = look.underline;
    if (thickness == null) return rect;
    return Rect.fromLTRB(
      rect.left,
      rect.bottom - thickness,
      rect.right,
      rect.bottom,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (look.rest != null || look.restRing != null) {
      for (final mark in marks) {
        final rect = _rectOf(mark);
        if (rect != null) _pill(canvas, rect, look.rest, look.restRing);
      }
    }
    final target = selected < 0 || selected >= marks.length
        ? null
        : _rectOf(marks[selected]);
    if (target == null) {
      place.shown = null;
      return;
    }
    final to = _lined(target);
    final rect = squashedRect(place.from ?? to, to, motion.value);
    place.shown = rect;
    _pill(canvas, rect, look.color, look.ring);
  }

  @override
  bool shouldRepaint(SquashPainter old) => true;
}
