import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kolektaku/widgets/squash_group.dart';
import 'package:kolektaku/widgets/squash_painter.dart';

Finder _canvas() => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is SquashPainter,
);

Rect squashRect(WidgetTester tester) {
  final paint = tester.widget<CustomPaint>(_canvas());
  final shown = (paint.painter! as SquashPainter).place.shown!;
  return shown.shift(tester.getTopLeft(find.byType(SquashGroup)));
}
