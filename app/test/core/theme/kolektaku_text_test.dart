import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/core/theme/kolektaku_text.dart';

typedef _Shape = ({double size, double line, int weight, double spacing});

_Shape _shape(double size, double line, int weight, double spacing) =>
    (size: size, line: line, weight: weight, spacing: spacing);

_Shape _shapeOf(TextStyle style) => (
  size: style.fontSize!,
  line: (style.fontSize! * style.height! * 100).round() / 100,
  weight: style.fontWeight!.value,
  spacing: style.letterSpacing!,
);

void main() {
  final text = kolektakuTextTheme();
  final wanted = {
    'pageTitle': (text.pageTitle, _shape(40, 44, 750, -1.4)),
    'pageTitleWide': (text.pageTitleWide, _shape(56, 60, 750, -2.2)),
    'heroTitle': (text.heroTitle, _shape(30, 34, 800, -0.5)),
    'heroTitleWide': (text.heroTitleWide, _shape(48, 52, 800, -1)),
    'faceTitle': (text.faceTitle, _shape(32, 36, 800, -0.6)),
    'faceTitleWide': (text.faceTitleWide, _shape(48, 52, 800, -1)),
    'episodeTitle': (text.episodeTitle, _shape(26, 32, 750, -0.3)),
    'sectionTitle': (text.sectionTitle, _shape(22, 28, 550, 0)),
    'shelfTitle': (text.shelfTitle, _shape(24, 30, 750, -0.6)),
    'cardTitle': (text.cardTitle, _shape(14, 18, 500, 0.15)),
    'wideCardTitle': (text.wideCardTitle, _shape(16, 21, 600, 0.25)),
    'rowTitle': (text.rowTitle, _shape(15, 20, 550, 0.15)),
    'body': (text.body, _shape(14, 20, 400, 0.25)),
    'cardMeta': (text.cardMeta, _shape(12, 16, 400, 0.25)),
    'label': (text.label, _shape(12, 16, 500, 0.1)),
    'badge': (text.badge, _shape(12, 16, 500, 0)),
    'rank': (text.rank, _shape(24, 28, 800, -0.5)),
  };

  wanted.forEach((name, pair) {
    test('$name follows the design', () {
      expect(_shapeOf(pair.$1), pair.$2);
      expect(pair.$1.fontFamily, brandFont);
    });
  });

  test('scores and ranks use digits of equal width', () {
    const even = [FontFeature.tabularFigures()];
    expect(text.badge.fontFeatures, even);
    expect(text.rank.fontFeatures, even);
  });
}
