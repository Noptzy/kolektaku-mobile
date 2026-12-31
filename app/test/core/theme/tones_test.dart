import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/accent_palette.dart';
import 'package:kolektaku/core/theme/tones.dart';

Matcher _near(int wanted) => predicate<Color>((color) {
  int channel(double value) => (value * 255).round();
  final want = Color(0xFF000000 | wanted);
  return (channel(color.r) - channel(want.r)).abs() <= 1 &&
      (channel(color.g) - channel(want.g)).abs() <= 1 &&
      (channel(color.b) - channel(want.b)).abs() <= 1;
}, 'within 1 of #${wanted.toRadixString(16).padLeft(6, '0')}');

Map<String, Color> _named(Tones tones) => {
  'lowest': tones.lowest,
  'surface': tones.surface,
  'low': tones.low,
  'container': tones.container,
  'high': tones.high,
  'highest': tones.highest,
  'ink': tones.ink,
  'quiet': tones.quiet,
  'outline': tones.outline,
  'faint': tones.faint,
  'primary': tones.primary,
  'onPrimary': tones.onPrimary,
  'primaryContainer': tones.primaryContainer,
  'onPrimaryContainer': tones.onPrimaryContainer,
};

const _calm = {
  'lowest': 0x040608,
  'surface': 0x0C0F12,
  'low': 0x13161A,
  'container': 0x191C1F,
  'high': 0x24272A,
  'highest': 0x303337,
  'ink': 0xF0F2F4,
  'quiet': 0xB9BEC4,
  'outline': 0x8A9096,
  'faint': 0x34383D,
  'primary': 0xECC166,
  'onPrimary': 0x2A1D00,
  'primaryContainer': 0x5A4411,
  'onPrimaryContainer': 0xF8EDD8,
};

const _titled = {
  'lowest': 0x080505,
  'surface': 0x120D0D,
  'low': 0x1A1515,
  'container': 0x1F1A1A,
  'high': 0x2A2525,
  'highest': 0x373131,
  'ink': 0xF4F1F1,
  'quiet': 0xC4BBBB,
  'outline': 0x968C8C,
  'faint': 0x3D3636,
  'primary': 0xFDB399,
  'onPrimary': 0x33160C,
  'primaryContainer': 0x623D30,
  'onPrimaryContainer': 0xFFE8E0,
};

void main() {
  final cases = {
    'default accent': (_named(Tones.fromAccent(defaultAccentColor)), _calm),
    'title hue 40': (_named(Tones.ofTitle(40)), _titled),
  };
  cases.forEach((name, pair) {
    group(name, () {
      pair.$2.forEach((token, wanted) {
        test(token, () => expect(pair.$1[token], _near(wanted)));
      });
    });
  });

  test('brown and olive grounds move to wine and forest', () {
    expect(groundOf(20), 20);
    expect(groundOf(40), 18);
    expect(groundOf(100), 142);
    expect(groundOf(200), 200);
  });
}
