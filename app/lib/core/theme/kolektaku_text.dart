import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const brandFont = 'Roboto Flex';

TextStyle words(
  double size,
  double line, {
  int weight = 400,
  double spacing = 0.25,
  bool even = false,
  Color? color,
}) => TextStyle(
  fontFamily: brandFont,
  fontSize: size,
  height: line / size,
  leadingDistribution: TextLeadingDistribution.even,
  letterSpacing: spacing,
  fontWeight: FontWeight(weight),
  fontFeatures: even ? const [FontFeature.tabularFigures()] : null,
  color: color,
);

ShadTextTheme kolektakuTextTheme({Color? quiet}) {
  return ShadTextTheme(
    family: brandFont,
    muted: words(14, 20, color: quiet),
    custom: {
      'pageTitle': words(40, 44, weight: 750, spacing: -1.4),
      'pageTitleWide': words(56, 60, weight: 750, spacing: -2.2),
      'headline': words(32, 40, weight: 800, spacing: -0.5),
      'heroTitle': words(30, 34, weight: 800, spacing: -0.5),
      'heroTitleWide': words(48, 52, weight: 800, spacing: -1),
      'faceTitle': words(32, 36, weight: 800, spacing: -0.6),
      'faceTitleWide': words(48, 52, weight: 800, spacing: -1),
      'episodeTitle': words(26, 32, weight: 750, spacing: -0.3),
      'wideCardTitle': words(16, 21, weight: 600),
      'rowTitle': words(15, 20, weight: 550, spacing: 0.15),
      'sectionTitle': words(22, 28, weight: 550, spacing: 0),
      'shelfTitle': words(24, 30, weight: 750, spacing: -0.6),
      'cardTitle': words(14, 18, weight: 500, spacing: 0.15),
      'cardMeta': words(12, 16),
      'badge': words(12, 16, weight: 500, spacing: 0, even: true),
      'label': words(12, 16, weight: 500, spacing: 0.1),
      'titleMedium': words(16, 24, weight: 500, spacing: 0.15),
      'body': words(14, 20),
      'rank': words(24, 28, weight: 800, spacing: -0.5, even: true),
    },
  );
}

extension KolektakuTextX on ShadTextTheme {
  TextStyle get pageTitle => custom['pageTitle']!;
  TextStyle get pageTitleWide => custom['pageTitleWide']!;
  TextStyle get headline => custom['headline']!;
  TextStyle get heroTitle => custom['heroTitle']!;
  TextStyle get heroTitleWide => custom['heroTitleWide']!;
  TextStyle get faceTitle => custom['faceTitle']!;
  TextStyle get faceTitleWide => custom['faceTitleWide']!;
  TextStyle get episodeTitle => custom['episodeTitle']!;
  TextStyle get wideCardTitle => custom['wideCardTitle']!;
  TextStyle get rowTitle => custom['rowTitle']!;
  TextStyle get sectionTitle => custom['sectionTitle']!;
  TextStyle get shelfTitle => custom['shelfTitle']!;
  TextStyle get cardTitle => custom['cardTitle']!;
  TextStyle get cardMeta => custom['cardMeta']!;
  TextStyle get badge => custom['badge']!;
  TextStyle get label => custom['label']!;
  TextStyle get titleMedium => custom['titleMedium']!;
  TextStyle get body => custom['body']!;
  TextStyle get rank => custom['rank']!;
}
