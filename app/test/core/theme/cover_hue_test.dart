import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/cover_hue.dart';
import 'package:kolektaku/core/theme/oklch.dart';
import 'package:kolektaku/data/providers/title_hue_provider.dart';

Uint8List _picture(Map<Color, int> colors) => Uint8List.fromList([
  for (final MapEntry(key: color, value: count) in colors.entries)
    for (var turn = 0; turn < count; turn++) ...[
      (color.r * 255).round(),
      (color.g * 255).round(),
      (color.b * 255).round(),
      255,
    ],
]);

const _red = Color(0xFFC03028);
const _blue = Color(0xFF2860C0);
const _grey = Color(0xFF808080);

double _apart(double one, double two) {
  final gap = (one - two).abs() % 360;
  return gap > 180 ? 360 - gap : gap;
}

void main() {
  test('a red cover is red and a blue cover is blue', () {
    expect(hueOfPixels(_picture({_red: 50})), closeTo(oklchOf(_red).hue, 0.5));
    expect(
      hueOfPixels(_picture({_blue: 50})),
      closeTo(oklchOf(_blue).hue, 0.5),
    );
  });

  test('the color with the most weight wins over grey and small spots', () {
    final hue = hueOfPixels(_picture({_grey: 500, _blue: 60, _red: 20}));
    expect(hue, closeTo(oklchOf(_blue).hue, 0.5));
  });

  test('grey, black, and white covers have no hue', () {
    expect(
      hueOfPixels(
        _picture({
          _grey: 40,
          const Color(0xFF000000): 40,
          const Color(0xFFFFFFFF): 40,
        }),
      ),
      isNull,
    );
    expect(hueOfPixels(Uint8List(0)), isNull);
  });

  test('hues around the 0 and 360 seam stay near it', () {
    for (final wanted in [2.0, 358.0]) {
      final hue = hueOfPixels(_picture({oklch(0.6, 0.12, wanted): 30}));
      expect(_apart(hue!, wanted), lessThan(2));
      expect(hue, inInclusiveRange(0, 360));
    }
  });

  test('the hue is read once per address and failures give none', () async {
    final asked = <String>[];
    final box = ProviderContainer(
      overrides: [
        coverPixelsProvider.overrideWithValue((url) async {
          asked.add(url);
          if (url == 'broken') throw StateError('no picture');
          return _picture({_red: 9});
        }),
      ],
    );
    addTearDown(box.dispose);
    expect(await box.read(titleHueProvider('a').future), isNotNull);
    await box.read(titleHueProvider('a').future);
    expect(await box.read(titleHueProvider('broken').future), isNull);
    expect(await box.read(titleHueProvider('').future), isNull);
    expect(asked, ['a', 'broken']);
  });
}
