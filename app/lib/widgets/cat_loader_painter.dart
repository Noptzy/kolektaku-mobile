import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'cat_loader_motion.dart';

const _ringShare = 0.045;
const _plateShare = 0.8;
const _sweep = math.pi * 0.7;
const _mouth = Offset(0.02, 0.17);
const _snackStart = Offset(0.62, 0.02);
const _snackShare = 0.09;

class CatPlatePainter extends CustomPainter {
  CatPlatePainter({required this.loop, required this.plate, required this.ring})
    : super(repaint: loop);

  final ValueListenable<double> loop;
  final Color plate;
  final Color ring;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    final middle = size.center(Offset.zero);
    final stroke = side * _ringShare;
    final rim = Rect.fromCircle(center: middle, radius: (side - stroke) / 2);
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    canvas
      ..drawCircle(middle, side * _plateShare / 2, Paint()..color = plate)
      ..drawArc(
        rim,
        0,
        math.pi * 2,
        false,
        line..color = ring.withValues(alpha: 0.18),
      )
      ..drawArc(
        rim,
        loop.value * math.pi * 2 - math.pi / 2,
        _sweep,
        false,
        line..color = plate,
      );
  }

  @override
  bool shouldRepaint(CatPlatePainter old) =>
      old.plate != plate || old.ring != ring;
}

class CatSnackPainter extends CustomPainter {
  CatSnackPainter({required this.loop, required this.color})
    : super(repaint: loop);

  final ValueListenable<double> loop;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pose = snackPoseAt(loop.value);
    if (pose.size <= 0) return;
    final side = size.shortestSide;
    final at = Offset.lerp(_snackStart, _mouth, pose.travel)!;
    final centre = size.center(Offset.zero) + at * side;
    final reach = side * _snackShare * pose.size;
    final play = Path()
      ..moveTo(-reach * 0.7, -reach)
      ..lineTo(reach, 0)
      ..lineTo(-reach * 0.7, reach)
      ..close();
    final fill = Paint()..color = color;
    final edge = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = reach * 0.5;
    canvas
      ..save()
      ..translate(centre.dx, centre.dy)
      ..rotate(pose.travel * math.pi)
      ..drawPath(play, fill)
      ..drawPath(play, edge)
      ..restore();
  }

  @override
  bool shouldRepaint(CatSnackPainter old) => old.color != color;
}
