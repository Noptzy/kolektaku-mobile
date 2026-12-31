import 'dart:async';

import 'package:flutter/foundation.dart';

const barsCalm = Duration(milliseconds: 2600);

class QuietBars extends ChangeNotifier {
  bool _shown = true;
  bool _held = false;
  Timer? _rest;

  bool get shown => _shown;

  void show() => _set(true);

  void hide() {
    if (_held) return;
    _rest?.cancel();
    _set(false);
  }

  void toggle() => _shown ? hide() : show();

  void wake() {
    show();
    _rest?.cancel();
    if (!_held) _rest = Timer(barsCalm, hide);
  }

  void hold({required bool on}) {
    _held = on;
    _rest?.cancel();
    if (!on) wake();
  }

  void _set(bool next) {
    if (_shown == next) return;
    _shown = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _rest?.cancel();
    super.dispose();
  }
}
