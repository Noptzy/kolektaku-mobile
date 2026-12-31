import 'dart:ui' show PointerDeviceKind;

import 'package:shadcn_ui/shadcn_ui.dart';

class DragScroll extends ShadScrollBehavior {
  const DragScroll();

  @override
  Set<PointerDeviceKind> get dragDevices => PointerDeviceKind.values.toSet();
}
