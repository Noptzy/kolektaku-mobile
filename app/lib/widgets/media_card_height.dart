import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';

const mediaCardMetaGap = 2.0;
const _titleSize = 14.0;
const _titleLine = 18.0;
const _metaSize = 12.0;
const _metaLine = 16.0;

double mediaCardHeight(double cardWidth, TextScaler scaler) {
  final title = 2 * scaler.scale(_titleSize) * _titleLine / _titleSize;
  final meta = scaler.scale(_metaSize) * _metaLine / _metaSize;
  return cardWidth / Sizes.posterAspect +
      Spacing.sm +
      title.ceilToDouble() +
      mediaCardMetaGap +
      meta.ceilToDouble();
}
