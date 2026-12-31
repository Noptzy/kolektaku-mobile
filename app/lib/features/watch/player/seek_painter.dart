import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

typedef MarkSpan = (double start, double end);

const waveLength = 32.0;
const waveTime = Duration(milliseconds: 1600);
const _waveHeight = 4.0;
const _track = 4.0;
const _gap = 6.0;
const _knob = Size(5, 22);
const _white = Color(0xFFFFFFFF);
const _restColor = Color(0x5CFFFFFF);
const _loadedColor = Color(0x66FFFFFF);

class SeekPainter extends CustomPainter {
  SeekPainter({
    required this.fraction,
    required this.loaded,
    required this.marks,
    required this.dragging,
    required this.playedColor,
    required this.markColor,
    required this.wave,
    required this.flow,
  }) : super(repaint: Listenable.merge([wave, flow]));

  final double fraction;
  final double loaded;
  final List<MarkSpan> marks;
  final bool dragging;
  final Color playedColor;
  final Color markColor;
  final Animation<double> wave;
  final ValueListenable<double> flow;

  RRect _bar(double left, double right, double middle) => RRect.fromLTRBR(
    left,
    middle - _track / 2,
    right,
    middle + _track / 2,
    const Radius.circular(_track / 2),
  );

  void _line(Canvas canvas, double left, double right, double middle, Color c) {
    if (right <= left) return;
    canvas.drawRRect(_bar(left, right, middle), Paint()..color = c);
  }

  Path _waves(double from, double to, double middle) {
    const half = waveLength / 2;
    final path = Path()..moveTo(from, middle);
    var up = true;
    for (var x = from; x < to; x += half) {
      final peak = middle + (up ? -2 : 2) * _waveHeight * wave.value;
      path.quadraticBezierTo(x + half / 2, peak, x + half, middle);
      up = !up;
    }
    return path;
  }

  void _stretch(
    Canvas canvas,
    double left,
    double right,
    double middle,
    Color color,
  ) {
    if (right <= left) return;
    if (wave.value == 0) return _line(canvas, left, right, middle, color);
    final start = flow.value * waveLength - waveLength * 1.25;
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(left, middle - 7, right, middle + 7))
      ..drawPath(
        _waves(start, right, middle),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = _track
          ..color = color,
      )
      ..restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final at = size.width * fraction.clamp(0.0, 1.0);
    final rest = at + _gap;
    _stretch(canvas, rest, size.width, middle, _restColor);
    _stretch(canvas, rest, size.width * loaded, middle, _loadedColor);
    for (final (start, end) in marks) {
      _stretch(canvas, size.width * start, size.width * end, middle, markColor);
    }
    _stretch(canvas, 0, at - _gap, middle, playedColor);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          at - 2,
          middle - _knob.height / 2,
          _knob.width,
          _knob.height,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = _white,
    );
  }

  @override
  bool shouldRepaint(SeekPainter old) =>
      old.fraction != fraction ||
      old.loaded != loaded ||
      old.dragging != dragging ||
      old.marks != marks ||
      old.playedColor != playedColor ||
      old.markColor != markColor;
}
