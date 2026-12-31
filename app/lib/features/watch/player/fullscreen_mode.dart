import 'package:flutter/services.dart';

import '../../../platform/desktop/desktop_window.dart';
import '../../../platform/device_kind.dart';

abstract class FullscreenMode {
  Future<void> enter();

  Future<void> exit();
}

class SystemFullscreenMode implements FullscreenMode {
  const SystemFullscreenMode();

  @override
  Future<void> enter() async {
    await SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  Future<void> exit() async {
    await SystemChrome.setPreferredOrientations(const []);
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }
}

class WindowFullscreenMode implements FullscreenMode {
  const WindowFullscreenMode({this.window = const DesktopWindow()});

  final DesktopWindow window;

  @override
  Future<void> enter() => window.setFullscreen(true);

  @override
  Future<void> exit() => window.setFullscreen(false);
}

class DeviceFullscreenMode implements FullscreenMode {
  const DeviceFullscreenMode();

  FullscreenMode get _real =>
      onWindows ? const WindowFullscreenMode() : const SystemFullscreenMode();

  @override
  Future<void> enter() => _real.enter();

  @override
  Future<void> exit() => _real.exit();
}
