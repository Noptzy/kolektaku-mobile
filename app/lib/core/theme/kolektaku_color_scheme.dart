import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'accent_palette.dart';
import 'tones.dart';

const _destructive = Color(0xFFC62F34);
const _white = Color(0xFFFFFFFF);
const starColor = Color(0xFFF5C33B);

ShadColorScheme schemeOfTones(Tones tones) {
  final ink = tones.ink;
  final primary = tones.primary;
  return ShadColorScheme(
    background: tones.surface,
    foreground: ink,
    card: tones.container,
    cardForeground: ink,
    popover: tones.high,
    popoverForeground: ink,
    primary: primary,
    primaryForeground: tones.onPrimary,
    secondary: tones.high,
    secondaryForeground: ink,
    muted: tones.container,
    mutedForeground: tones.quiet,
    accent: tones.high,
    accentForeground: ink,
    destructive: _destructive,
    destructiveForeground: _white,
    border: tones.faint,
    input: tones.faint,
    ring: primary,
    selection: accentSelectionColor(primary),
    custom: {
      'favorite': const Color(0xFFF0386B),
      'score': starColor,
      'onScore': const Color(0xFF1A1404),
      'scrim': const Color(0xB80C0C0E),
      'lowest': tones.lowest,
      'low': tones.low,
      'highest': tones.highest,
      'outline': tones.outline,
      'primaryContainer': tones.primaryContainer,
      'onPrimaryContainer': tones.onPrimaryContainer,
      'tertiaryContainer': tones.tertiaryContainer,
      'onTertiaryContainer': tones.onTertiaryContainer,
      'focus': tones.focus,
      'pick': tones.pick,
      'onPick': tones.onPick,
    },
  );
}

ShadColorScheme kolektakuColorScheme(Color accent) =>
    schemeOfTones(Tones.fromAccent(accent));

final kolektakuDarkColorScheme = kolektakuColorScheme(defaultAccentColor);

extension KolektakuColorSchemeX on ShadColorScheme {
  Color get favorite => custom['favorite']!;
  Color get score => custom['score']!;
  Color get onScore => custom['onScore']!;
  Color get scrim => custom['scrim']!;
  Color get lowest => custom['lowest']!;
  Color get low => custom['low']!;
  Color get highest => custom['highest']!;
  Color get outline => custom['outline']!;
  Color get primaryContainer => custom['primaryContainer']!;
  Color get onPrimaryContainer => custom['onPrimaryContainer']!;
  Color get tertiaryContainer => custom['tertiaryContainer']!;
  Color get onTertiaryContainer => custom['onTertiaryContainer']!;
  Color get focus => custom['focus']!;
  Color get pick => custom['pick']!;
  Color get onPick => custom['onPick']!;
}
