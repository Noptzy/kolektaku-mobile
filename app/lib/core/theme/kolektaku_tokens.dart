import 'package:flutter/widgets.dart';

abstract final class Spacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double screenGutter = 16;
}

abstract final class Radii {
  static const double field = 12;
  static const double poster = 20;
  static const double card = 24;
  static const double joint = 6;
  static const double small = 14;
  static const double chip = 999;
  static const double sheet = 28;

  static BorderRadius get posterShape => BorderRadius.circular(poster);
  static BorderRadius get cardShape => BorderRadius.circular(card);
  static BorderRadius get chipShape => BorderRadius.circular(chip);

  static BorderRadius stacked(int index, int count) => BorderRadius.vertical(
    top: Radius.circular(index == 0 ? card : joint),
    bottom: Radius.circular(index == count - 1 ? card : joint),
  );

  static BorderRadius joined(int index, int count, double outer) =>
      BorderRadius.horizontal(
        left: Radius.circular(index == 0 ? outer : joint),
        right: Radius.circular(index == count - 1 ? outer : joint),
      );
}

abstract final class Sizes {
  static const double touchTarget = 48;
  static const double posterAspect = 2 / 3;
  static const double railPosterWidth = 126;
  static const double widePosterWidth = 168;
}

abstract final class Motion {
  static const Duration quick = Duration(milliseconds: 150);
  static const Duration regular = Duration(milliseconds: 250);
  static const Curve out = Cubic(0.23, 1, 0.32, 1);
}
