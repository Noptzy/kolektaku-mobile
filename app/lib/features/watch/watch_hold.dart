import 'package:flutter/widgets.dart';

import '../../platform/device_kind.dart';
import '../../platform/pip.dart';
import '../../platform/screen_awake.dart';
import 'awake_guard.dart';
import 'mini/mini_player.dart';
import 'watch_controller.dart';
import 'watch_request.dart';

class WatchHold {
  WatchHold._({
    required this.mini,
    required this.pip,
    required this.awake,
    required this.ownsPip,
  });

  factory WatchHold.of(
    BuildContext context, {
    PipHost? pip,
    ScreenAwake? awake,
  }) {
    final mini = MiniPlayer.of(context);
    return WatchHold._(
      mini: mini,
      pip: pip ?? mini?.pip ?? devicePip(),
      awake: mini?.awake ?? AwakeGuard(awake ?? ChannelScreenAwake()),
      ownsPip: pip == null && mini == null,
    );
  }

  final MiniPlayer? mini;
  final PipHost pip;
  final AwakeGuard awake;
  final bool ownsPip;
  late final WatchController controller;

  bool begin(
    WatchRequest request,
    WatchController Function(PipHost pip) fresh,
  ) {
    final returned = mini?.take(request);
    controller = returned ?? fresh(pip);
    return returned != null;
  }

  bool get away => mini?.shows(controller) ?? false;

  void leave() => mini?.keep(controller, null);

  void end() {
    if (mini?.adopt(controller) ?? false) return;
    mini == null ? awake.dispose() : awake.follow(null);
    controller.dispose();
    if (ownsPip) pip.dispose();
  }
}
