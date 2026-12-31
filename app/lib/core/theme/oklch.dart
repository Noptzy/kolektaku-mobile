import 'dart:math';
import 'dart:ui';

typedef Oklch = ({double light, double chroma, double hue});

double _encoded(double value) {
  final linear = value.clamp(0.0, 1.0);
  return linear <= 0.0031308
      ? 12.92 * linear
      : 1.055 * pow(linear, 1 / 2.4) - 0.055;
}

double _decoded(double value) => value <= 0.04045
    ? value / 12.92
    : pow((value + 0.055) / 1.055, 2.4).toDouble();

double _root(double value) => pow(max(value, 0), 1 / 3).toDouble();

Color oklch(double light, double chroma, double hue, [double alpha = 1]) {
  final a = chroma * cos(hue * pi / 180);
  final b = chroma * sin(hue * pi / 180);
  final l = pow(light + 0.3963377774 * a + 0.2158037573 * b, 3).toDouble();
  final m = pow(light - 0.1055613458 * a - 0.0638541728 * b, 3).toDouble();
  final s = pow(light - 0.0894841775 * a - 1.2914855480 * b, 3).toDouble();
  return Color.from(
    alpha: alpha,
    red: _encoded(4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s),
    green: _encoded(-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s),
    blue: _encoded(-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s),
  );
}

Oklch oklchOf(Color color) {
  final r = _decoded(color.r);
  final g = _decoded(color.g);
  final b = _decoded(color.b);
  final l = _root(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
  final m = _root(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
  final s = _root(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
  final light = 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s;
  final x = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s;
  final y = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
  final hue = atan2(y, x) * 180 / pi;
  return (
    light: light,
    chroma: sqrt(x * x + y * y),
    hue: hue < 0 ? hue + 360 : hue,
  );
}
