import 'package:flutter/widgets.dart';

const _steps = 100;

typedef GradientMark = (double place, Color color);

Color _colorAt(List<GradientMark> marks, double place) {
  if (place <= marks.first.$1) return marks.first.$2;
  for (var index = 1; index < marks.length; index++) {
    final (from, first) = marks[index - 1];
    final (to, last) = marks[index];
    if (place <= to) {
      return Color.lerp(first, last, (place - from) / (to - from))!;
    }
  }
  return marks.last.$2;
}

LinearGradient fineGradient(
  List<GradientMark> marks, {
  Alignment begin = Alignment.centerLeft,
  Alignment end = Alignment.centerRight,
}) => LinearGradient(
  begin: begin,
  end: end,
  colors: [
    for (var step = 0; step <= _steps; step++) _colorAt(marks, step / _steps),
  ],
  stops: [for (var step = 0; step <= _steps; step++) step / _steps],
);
