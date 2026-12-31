import 'package:flutter/widgets.dart';

abstract final class Glass {
  static const double blurSigma = 24;
  static const double fill = 0.62;
  static const double saturate = 1.7;
  static const double dim = 0.6;
  static const Color ring = Color(0x12FFFFFF);
  static const Color top = Color(0x2EFFFFFF);
  static const Color shadowColor = Color(0x5C000000);
  static const double shadowBlur = 13;
  static const double shadowOffsetY = 8;
}

abstract final class DockMetrics {
  static const double height = 64;
  static const double sideInset = 16;
  static const double maxWidth = 400;
  static const double gapAboveSystem = 12;
  static const double contentGap = 36;
  static const double radius = 32;
  static const double itemPadding = 6;
  static const double railWidth = 82;
  static const double railPlate = 64;
  static const double railLeft = 14;
  static const double railClearance = 72;

  static double bottomOffset(double systemBottom) =>
      systemBottom + gapAboveSystem;

  static double clearance(double systemBottom) =>
      bottomOffset(systemBottom) + height + contentGap;
}
