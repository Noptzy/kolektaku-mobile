import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../reader/quiet_bars.dart';

void barsFollow(QuietBars bars, ScrollNotification notice) {
  if (notice is! UserScrollNotification) return;
  switch (notice.direction) {
    case ScrollDirection.reverse:
      bars.hide();
    case ScrollDirection.forward:
      bars.wake();
    case ScrollDirection.idle:
  }
}

void glideBy(ScrollController scroll, double share) {
  if (!scroll.hasClients) return;
  final position = scroll.position;
  scroll.animateTo(
    (position.pixels + share * position.viewportDimension).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    ),
    duration: Motion.quick,
    curve: Motion.out,
  );
}
