import 'package:flutter/widgets.dart';

import '../../../core/theme/kolektaku_tokens.dart';

const _time = Duration(milliseconds: 520);
const _fromTop = 0.1;

void glideTo(GlobalKey place) {
  final spot = place.currentContext;
  if (spot == null) return;
  Scrollable.ensureVisible(
    spot,
    alignment: _fromTop,
    duration: MediaQuery.disableAnimationsOf(spot) ? Duration.zero : _time,
    curve: Motion.out,
  );
}
