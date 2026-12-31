import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'oklch.dart';

const _bins = 24;
const _binWidth = 360 / _bins;
const _leastChroma = 0.04;
const _darkest = 0.2;
const _brightest = 0.9;

double? hueOfPixels(Uint8List rgba) {
  final weight = List.filled(_bins, 0.0);
  final east = List.filled(_bins, 0.0);
  final north = List.filled(_bins, 0.0);
  for (var at = 0; at + 3 < rgba.length; at += 4) {
    final own = oklchOf(
      Color.fromARGB(255, rgba[at], rgba[at + 1], rgba[at + 2]),
    );
    if (own.chroma < _leastChroma) continue;
    if (own.light < _darkest || own.light > _brightest) continue;
    final bin = (own.hue / _binWidth).floor() % _bins;
    final angle = own.hue * pi / 180;
    weight[bin] += own.chroma;
    east[bin] += cos(angle) * own.chroma;
    north[bin] += sin(angle) * own.chroma;
  }
  var heaviest = 0;
  for (var bin = 1; bin < _bins; bin++) {
    if (weight[bin] > weight[heaviest]) heaviest = bin;
  }
  if (weight[heaviest] == 0) return null;
  final hue = atan2(north[heaviest], east[heaviest]) * 180 / pi;
  return hue < 0 ? hue + 360 : hue;
}
