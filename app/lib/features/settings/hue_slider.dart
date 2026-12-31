import '../../core/theme/accent_palette.dart';

const _gradientStopCount = 13;

final hueTrackGradientColors = [
  for (var step = 0; step < _gradientStopCount; step++)
    accentColorFromHue(step * 360 / (_gradientStopCount - 1)),
];
