import 'package:flutter/widgets.dart';

import '../../../core/theme/screen_room.dart';

const wordsFrom = 560.0;
const _phoneCorner = 24.0;
const _wideCorner = 28.0;

class PlayerRoom {
  const PlayerRoom({
    required this.wide,
    required this.fullscreen,
    this.safe = EdgeInsets.zero,
  });

  factory PlayerRoom.of(BuildContext context, {required bool fullscreen}) =>
      PlayerRoom(
        wide: ScreenRoom.of(context).wide,
        fullscreen: fullscreen,
        safe: fullscreen ? MediaQuery.paddingOf(context) : EdgeInsets.zero,
      );

  final bool wide;
  final bool fullscreen;
  final EdgeInsets safe;

  EdgeInsets get top {
    if (fullscreen) return safe + const EdgeInsets.fromLTRB(20, 14, 20, 0);
    final edge = wide ? 16.0 : 8.0;
    return EdgeInsets.fromLTRB(edge, edge, edge, 0);
  }

  EdgeInsets get low {
    if (fullscreen) return safe + const EdgeInsets.fromLTRB(24, 0, 24, 12);
    return wide
        ? const EdgeInsets.fromLTRB(20, 0, 20, 12)
        : const EdgeInsets.fromLTRB(12, 0, 12, 6);
  }

  double get aboveLow => wide || fullscreen ? 50 : 28;

  double gapIn(double width) => wide ? 20 : (width * 0.032).clamp(8.0, 24.0);

  double get stepSize => wide ? 56 : 46;

  Size get playSize => switch ((wide, fullscreen)) {
    (true, true) => const Size(92, 84),
    (true, false) => const Size(76, 70),
    (false, true) => const Size(64, 60),
    (false, false) => const Size(54, 50),
  };

  double cornerOf({required bool playing}) =>
      playSize.height * (playing ? 0.34 : 0.5);

  BorderRadius get corners => fullscreen
      ? BorderRadius.zero
      : wide
      ? BorderRadius.circular(_wideCorner)
      : const BorderRadius.vertical(bottom: Radius.circular(_phoneCorner));
}
