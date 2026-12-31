import 'dart:math';

import 'package:flutter/widgets.dart';

const _leastEpisode = 360.0;
const _leastChapter = 280.0;
const _wideGap = 8.0;
const _phoneGap = 2.0;
const _outer = Radius.circular(24);
const _joint = Radius.circular(6);
const _wideCorners = BorderRadius.all(Radius.circular(20));

@immutable
class UnitShape {
  const UnitShape._(this.columns, this.gap);

  factory UnitShape.of({
    required double room,
    required bool wide,
    required bool isBook,
  }) {
    if (!wide) return const UnitShape._(1, _phoneGap);
    final least = isBook ? _leastChapter : _leastEpisode;
    return UnitShape._(
      max(1, ((room + _wideGap) / (least + _wideGap)).floor()),
      _wideGap,
    );
  }

  final int columns;
  final double gap;

  BorderRadius cornersOf(int index, int count) => gap == _wideGap
      ? _wideCorners
      : BorderRadius.vertical(
          top: index == 0 ? _outer : _joint,
          bottom: index == count - 1 ? _outer : _joint,
        );
}
