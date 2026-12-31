import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'accent_palette.dart';
import 'kolektaku_color_scheme.dart';
import 'kolektaku_text.dart';
import 'kolektaku_tokens.dart';
import 'tones.dart';

const _pill = ShadButtonTheme(
  decoration: ShadDecoration(
    border: ShadBorder(radius: BorderRadius.all(Radius.circular(Radii.chip))),
  ),
);

ShadThemeData themeOfTones(Tones tones) {
  final scheme = schemeOfTones(tones);
  return ShadThemeData(
    brightness: Brightness.dark,
    colorScheme: scheme,
    textTheme: kolektakuTextTheme(quiet: scheme.mutedForeground),
    radius: BorderRadius.circular(Radii.field),
    primaryButtonTheme: _pill,
    secondaryButtonTheme: _pill,
    destructiveButtonTheme: _pill,
    outlineButtonTheme: _pill,
    ghostButtonTheme: _pill,
    sheetTheme: ShadSheetTheme(
      radius: const BorderRadius.vertical(top: Radius.circular(Radii.sheet)),
      removeBorderRadiusWhenTiny: false,
      backgroundColor: scheme.card,
      border: Border.all(color: const Color(0x00000000), width: 0),
      shadows: const [],
    ),
  );
}

ShadThemeData kolektakuDarkTheme({Color accent = defaultAccentColor}) =>
    themeOfTones(Tones.fromAccent(accent));

const _toneChange = Duration(milliseconds: 450);

class TitleTones extends StatelessWidget {
  const TitleTones({super.key, required this.hue, required this.child});

  final double? hue;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final own = hue;
    return ShadAnimatedTheme(
      data: own == null
          ? ShadTheme.of(context)
          : themeOfTones(Tones.ofTitle(own)),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _toneChange,
      child: child,
    );
  }
}
