import 'package:flutter/widgets.dart';

class GlassChoice extends InheritedWidget {
  const GlassChoice({super.key, required this.on, required super.child});

  final bool on;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassChoice>()?.on ?? true;

  @override
  bool updateShouldNotify(GlassChoice old) => on != old.on;
}
