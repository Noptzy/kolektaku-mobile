import 'dart:typed_data';
import 'dart:ui';

import 'oklch.dart';

const _solid = 128;
const _readable = 0.45;
const _leastShare = 0.08;

bool logoIsTooDark(Uint8List rgba) {
  var seen = 0;
  var readable = 0;
  for (var at = 0; at + 3 < rgba.length; at += 4) {
    if (rgba[at + 3] < _solid) continue;
    seen++;
    final own = oklchOf(
      Color.fromARGB(255, rgba[at], rgba[at + 1], rgba[at + 2]),
    );
    if (own.light > _readable) readable++;
  }
  return seen > 0 && readable / seen < _leastShare;
}
