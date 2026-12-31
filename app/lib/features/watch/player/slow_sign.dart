import 'dart:async';

import 'package:flutter/foundation.dart';

const slowAfter = Duration(milliseconds: 1500);
const _longest = Duration(seconds: 40);

class SlowSign extends ValueNotifier<bool> {
  SlowSign() : super(false);

  Timer? _timer;

  void start() {
    _timer?.cancel();
    _timer = Timer(slowAfter, () {
      value = true;
      _timer = Timer(_longest, stop);
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    value = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
