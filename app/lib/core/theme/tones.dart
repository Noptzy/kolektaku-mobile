import 'dart:math';
import 'dart:ui';

import 'accent_palette.dart';
import 'oklch.dart';

const _calmVivid = 0.12;
const _titleVivid = 0.095;
const _calmHue = 84.0;
const _calmGround = 250.0;
const _tint = 0.008;
const _brownFrom = 34.0;
const _brownMiddle = 80.0;
const _brownTo = 120.0;
const _wine = 18.0;
const _aside = 60.0;
const _forest = 142.0;

double groundOf(double hue) {
  if (hue < _brownFrom || hue > _brownTo) return hue;
  return hue < _brownMiddle ? _wine : _forest;
}

class Tones {
  const Tones({required this.hue, required this.ground, required this.vivid});

  factory Tones.fromAccent(Color accent) {
    if (accent == defaultAccentColor) {
      return const Tones(hue: _calmHue, ground: _calmGround, vivid: _calmVivid);
    }
    final own = oklchOf(accent);
    return Tones(
      hue: own.hue,
      ground: _calmGround,
      vivid: min(own.chroma, _calmVivid),
    );
  }

  Tones.ofTitle(this.hue) : ground = groundOf(hue), vivid = _titleVivid;

  final double hue;
  final double ground;
  final double vivid;

  Color _neutral(double light, [double chroma = _tint]) =>
      oklch(light, chroma, ground);

  Color get lowest => _neutral(0.12);
  Color get surface => _neutral(0.165);
  Color get low => _neutral(0.2);
  Color get container => _neutral(0.225);
  Color get high => _neutral(0.27);
  Color get highest => _neutral(0.32);
  Color get ink => _neutral(0.96, 0.004);
  Color get quiet => _neutral(0.8, 0.01);
  Color get outline => _neutral(0.65, 0.012);
  Color get faint => _neutral(0.34, 0.01);
  Color get primary => oklch(0.83, vivid, hue);
  Color get onPrimary => oklch(0.24, min(vivid, 0.05), hue);
  Color get primaryContainer => oklch(0.4, vivid * 0.6, hue);
  Color get onPrimaryContainer => oklch(0.95, min(vivid, 0.03), hue);

  Color get tertiaryContainer => oklch(0.38, 0.05, hue + _aside);
  Color get onTertiaryContainer => oklch(0.94, 0.03, hue + _aside);

  Color get focus => oklch(0.83, 0.04, hue);

  Color get pick => oklch(0.94, 0.01, hue);
  Color get onPick => oklch(0.21, 0.014, hue);

  @override
  bool operator ==(Object other) =>
      other is Tones &&
      other.hue == hue &&
      other.ground == ground &&
      other.vivid == vivid;

  @override
  int get hashCode => Object.hash(hue, ground, vivid);
}
