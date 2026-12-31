import 'dart:async';

import 'package:flutter/foundation.dart';

const embedFailure = 'Judul ini belum bisa diputar. Coba lagi sebentar lagi.';
const readyPatience = Duration(seconds: 8);

class EmbedDeadline {
  Timer? _timer;

  void give(Duration limit, VoidCallback onLate) {
    lift();
    _timer = Timer(limit, onLate);
  }

  void lift() {
    _timer?.cancel();
    _timer = null;
  }
}
