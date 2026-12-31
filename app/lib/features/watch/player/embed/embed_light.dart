import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../src/rust/dto/settings.dart';
import '../playback_engine.dart';
import 'embed_remote.dart';

mixin EmbedLight on EmbedRemote implements PictureLightControl {
  @protected
  final ValueNotifier<bool> heardDeep = ValueNotifier(false);
  @protected
  void hearDeep({required bool deep}) => heardDeep.value = deep;

  PictureLightDto _light = PictureLightDto.auto;

  @override
  ValueListenable<bool> get deepColor => heardDeep;

  @override
  void setLight(PictureLightDto light) {
    if (_light == light) return;
    _light = light;
    sendLight();
  }

  @protected
  void remindLight() {
    if (_light != PictureLightDto.auto) sendLight();
  }

  @protected
  void sendLight() => unawaited(pageLink?.light(_light.name));
}
