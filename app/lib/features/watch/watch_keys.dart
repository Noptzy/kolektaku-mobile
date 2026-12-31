import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../src/rust/dto/sources.dart';
import 'watch_controller.dart';

const _short = Duration(seconds: 5);
const _long = Duration(seconds: 10);

class WatchKeys extends StatelessWidget {
  const WatchKeys({
    super.key,
    required this.controller,
    required this.fullscreen,
    required this.onFullscreen,
    required this.onInteract,
    required this.child,
  });

  final WatchController controller;
  final bool fullscreen;
  final VoidCallback onFullscreen;
  final VoidCallback onInteract;
  final Widget child;

  VoidCallback? _step(UnitDto? unit) =>
      unit == null ? null : () => controller.goTo(unit);

  VoidCallback? _actionOf(LogicalKeyboardKey key) {
    final playing = controller.session;
    void skip(Duration step) => playing?.skip(step);
    if (key == LogicalKeyboardKey.keyF) return onFullscreen;
    if (key == LogicalKeyboardKey.escape) {
      return fullscreen ? onFullscreen : null;
    }
    if (HardwareKeyboard.instance.isShiftPressed) {
      if (key == LogicalKeyboardKey.keyN) return _step(controller.next);
      if (key == LogicalKeyboardKey.keyP) return _step(controller.previous);
    }
    if (playing == null) return null;
    return switch (key) {
      LogicalKeyboardKey.space ||
      LogicalKeyboardKey.keyK ||
      LogicalKeyboardKey.mediaPlayPause => playing.togglePlay,
      LogicalKeyboardKey.arrowLeft => () => skip(-_short),
      LogicalKeyboardKey.arrowRight => () => skip(_short),
      LogicalKeyboardKey.keyJ => () => skip(-_long),
      LogicalKeyboardKey.keyL => () => skip(_long),
      _ => null,
    };
  }

  bool get _typing {
    final focused = FocusManager.instance.primaryFocus?.context;
    return focused?.widget is EditableText ||
        focused?.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _hear(FocusNode node, KeyEvent event) {
    final keyboard = HardwareKeyboard.instance;
    final other =
        keyboard.isControlPressed ||
        keyboard.isMetaPressed ||
        keyboard.isAltPressed;
    if (event is KeyUpEvent || other || _typing) return KeyEventResult.ignored;
    final action = _actionOf(event.logicalKey);
    if (action == null) return KeyEventResult.ignored;
    action();
    onInteract();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) =>
      Focus(autofocus: true, onKeyEvent: _hear, child: child);
}
