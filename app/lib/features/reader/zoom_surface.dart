import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'pinch_touch.dart';
import 'reader_zoom.dart';

class ZoomSurface extends StatelessWidget {
  const ZoomSurface({super.key, required this.model, required this.builder});

  final ReaderZoom model;
  final Widget Function(BuildContext context, double side) builder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final room = box.biggest;
      return PinchTouch(
        onStart: model.startPinch,
        onPinch: (ratio, from, to) => model.setZoom(
          model.zoom * ratio,
          room.width,
          focal: to,
          from: from,
        ),
        onSlide: (by) => model.panBy(by.dx, room.width),
        onEnd: () => model.endPinch(room.width),
        child: ListenableBuilder(
          listenable: model,
          builder: (context, _) => _scaled(context, room),
        ),
      );
    },
  );

  Widget _scaled(BuildContext context, Size room) {
    final page = model.pageWidthOf(room.width);
    final width = math.max(room.width / model.zoom, page);
    final height = room.height / model.zoom;
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topLeft,
        minWidth: width,
        maxWidth: width,
        minHeight: height,
        maxHeight: height,
        child: Transform(
          transform: Matrix4.identity()
            ..translateByDouble(model.pan, 0, 0, 1)
            ..scaleByDouble(model.zoom, model.zoom, 1, 1),
          child: builder(context, (width - page) / 2),
        ),
      ),
    );
  }
}
