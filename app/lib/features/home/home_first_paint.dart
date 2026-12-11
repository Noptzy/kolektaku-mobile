import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class HomeFirstPaint extends Notifier<bool> {
  @override
  bool build() => false;

  void markPaintedAfterThisFrame() {
    if (state) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.mounted && !state) state = true;
    });
  }
}

final homeFirstPaintProvider = NotifierProvider<HomeFirstPaint, bool>(
  HomeFirstPaint.new,
);
