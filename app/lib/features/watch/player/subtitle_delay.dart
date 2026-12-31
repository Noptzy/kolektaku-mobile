import 'package:flutter/foundation.dart';

import 'playback_engine.dart';
import 'player_extras.dart';

extension SubtitleDelay on PlayerExtras {
  ValueListenable<Map<String, Duration>>? get heardShifts =>
      heardShiftsOf(engine);

  Duration get subtitleDelay =>
      subtitleShift.value +
      (heardShifts?.value[subtitle.value?.url] ?? Duration.zero);
}
