import 'package:flutter_riverpod/flutter_riverpod.dart';

class ShellHue extends Notifier<double?> {
  @override
  double? build() => null;

  void show(double? hue) => state = hue;
}

final homeHueProvider = NotifierProvider<ShellHue, double?>(ShellHue.new);
