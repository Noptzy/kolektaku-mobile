import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'stack_metrics.dart';

class ScrollAnchor {
  ScrollAnchor({required this.metrics});

  final StackMetrics metrics;
  double _appliedZoom = 1;

  void hold(ScrollController scroll) {
    if (scroll.hasClients) scroll.jumpTo(scroll.position.pixels);
  }

  void followZoom(
    ScrollController scroll,
    double zoom, {
    required double view,
    double fromY = 0,
    double toY = 0,
  }) {
    if (zoom == _appliedZoom && fromY == toY) return;
    if (scroll.hasClients) {
      final position = scroll.position;
      final whole = position.maxScrollExtent + position.viewportDimension;
      final held = position.pixels + fromY / _appliedZoom;
      final last = math.max(whole - view / zoom, 0.0);
      scroll.jumpTo((held - toY / zoom).clamp(0.0, last));
    }
    _appliedZoom = zoom;
  }

  void keepPlace({
    required ScrollController scroll,
    required double width,
    required int chapter,
    required int index,
    required double aspect,
    required bool above,
  }) {
    final heights = metrics.heightsOf(chapter);
    final before = heights.heightOf(index, width);
    if (!metrics.recordAspect(chapter, index, aspect)) return;
    final shift = heights.heightOf(index, width) - before;
    if (above && scroll.hasClients) {
      scroll.jumpTo(scroll.position.pixels + shift);
    }
  }
}
