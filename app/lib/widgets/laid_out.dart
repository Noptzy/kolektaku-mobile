import 'package:flutter/widgets.dart';

bool isLaidOut(BuildContext context) {
  final box = context.findRenderObject();
  return box is RenderBox && box.attached && box.hasSize;
}
