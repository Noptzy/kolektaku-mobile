import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/animation.dart';

const squashDuration = Duration(milliseconds: 420);
const _lead = Interval(0, 0.6, curve: Curves.easeOutCubic);
const _trail = Interval(0.18, 1, curve: Cubic(0.34, 1.4, 0.5, 1));
const _flattest = 0.7;
const _tallest = 1.06;
const _tightest = 0.86;

double _edge(double from, double to, double t, {required bool leads}) =>
    lerpDouble(from, to, (leads ? _lead : _trail).transform(t))!;

(double, double) _side(
  double fromA,
  double fromB,
  double toA,
  double toB,
  double t,
) {
  final forward = toA + toB >= fromA + fromB;
  final a = _edge(fromA, toA, t, leads: !forward);
  final b = _edge(fromB, toB, t, leads: forward);
  final least = (toB - toA) * _tightest;
  if (b - a >= least) return (a, b);
  return forward ? (b - least, b) : (a, a + least);
}

Rect squashedRect(Rect from, Rect to, double t) {
  if (t >= 1 || from == to) return to;
  final (left, right) = _side(from.left, from.right, to.left, to.right, t);
  final (top, bottom) = _side(from.top, from.bottom, to.top, to.bottom, t);
  if ((from.top - to.top).abs() > 1) {
    return Rect.fromLTRB(left, top, right, bottom);
  }
  final usual = lerpDouble(from.width, to.width, t)!;
  final width = math.max(1, right - left);
  final scale = math.sqrt(usual / width).clamp(_flattest, _tallest);
  final half = (bottom - top) * scale / 2;
  final middle = (top + bottom) / 2;
  return Rect.fromLTRB(left, middle - half, right, middle + half);
}
