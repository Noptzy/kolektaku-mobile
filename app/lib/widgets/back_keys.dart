import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

typedef GoBack = Future<bool> Function();

class BackKeys extends StatelessWidget {
  const BackKeys({super.key, required this.onBack, required this.child});

  final GoBack onBack;
  final Widget child;

  KeyEventResult _hear(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey != LogicalKeyboardKey.escape) {
      return KeyEventResult.ignored;
    }
    onBack();
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (event) {
      if (event.buttons & kBackMouseButton != 0) onBack();
    },
    child: Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onKeyEvent: _hear,
      child: child,
    ),
  );
}
