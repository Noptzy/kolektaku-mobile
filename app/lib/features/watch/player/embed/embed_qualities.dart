import 'package:flutter/foundation.dart';

import '../playback_engine.dart';
import '../video_quality.dart';

mixin EmbedQualities implements LiveQualities {
  @protected
  final ValueNotifier<List<VideoQuality>> heardQualities = ValueNotifier(
    const [],
  );

  @override
  ValueListenable<List<VideoQuality>> get liveQualities => heardQualities;

  Future<List<VideoQuality>> qualities() async => heardQualities.value;
}
