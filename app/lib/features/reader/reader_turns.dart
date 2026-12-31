import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'reader_look.dart';

const _edge = 0.3;
const _line = 0.14;
const _screenful = 0.88;
const _wheelRest = Duration(milliseconds: 260);
const _wheelLeast = 12.0;

class ReaderTurns extends StatefulWidget {
  const ReaderTurns({
    super.key,
    required this.look,
    required this.onTurn,
    required this.onGlide,
    required this.onSize,
    required this.onMiddle,
    required this.child,
  });

  final ReaderLook look;
  final ValueChanged<int> onTurn;
  final ValueChanged<double> onGlide;
  final ValueChanged<int> onSize;
  final VoidCallback onMiddle;
  final Widget child;

  @override
  State<ReaderTurns> createState() => _ReaderTurnsState();
}

class _ReaderTurnsState extends State<ReaderTurns> {
  final FocusNode _node = FocusNode(debugLabel: 'reader');
  Duration? _lastWheel;
  final Set<int> _fingers = {};
  bool _crowded = false;

  @override
  void dispose() {
    _node.dispose();
    super.dispose();
  }

  int _toward(int side) => widget.look.back ? -side : side;

  KeyEventResult _hear(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final keys = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (keys.isControlPressed) return _sized(key);
    if (keys.isMetaPressed || keys.isAltPressed) return KeyEventResult.ignored;
    if (key == LogicalKeyboardKey.space && !_node.hasPrimaryFocus) {
      return KeyEventResult.ignored;
    }
    return widget.look.paged
        ? _paged(key, back: keys.isShiftPressed)
        : _scrolled(key, back: keys.isShiftPressed);
  }

  KeyEventResult _sized(LogicalKeyboardKey key) {
    final step = switch (key) {
      LogicalKeyboardKey.equal ||
      LogicalKeyboardKey.add ||
      LogicalKeyboardKey.numpadAdd => 1,
      LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract => -1,
      LogicalKeyboardKey.digit0 || LogicalKeyboardKey.numpad0 => 0,
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    widget.onSize(step);
    return KeyEventResult.handled;
  }

  KeyEventResult _paged(LogicalKeyboardKey key, {required bool back}) {
    final step = switch (key) {
      LogicalKeyboardKey.arrowRight => _toward(1),
      LogicalKeyboardKey.arrowLeft => _toward(-1),
      LogicalKeyboardKey.arrowDown || LogicalKeyboardKey.pageDown => 1,
      LogicalKeyboardKey.arrowUp || LogicalKeyboardKey.pageUp => -1,
      LogicalKeyboardKey.space => back ? -1 : 1,
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    widget.onTurn(step);
    return KeyEventResult.handled;
  }

  KeyEventResult _scrolled(LogicalKeyboardKey key, {required bool back}) {
    final share = switch (key) {
      LogicalKeyboardKey.arrowDown => _line,
      LogicalKeyboardKey.arrowUp => -_line,
      LogicalKeyboardKey.pageDown => _screenful,
      LogicalKeyboardKey.pageUp => -_screenful,
      LogicalKeyboardKey.space => back ? -_screenful : _screenful,
      _ => null,
    };
    if (share == null) return KeyEventResult.ignored;
    widget.onGlide(share);
    return KeyEventResult.handled;
  }

  void _wheel(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    final by = event.scrollDelta.dy;
    if (by.abs() < _wheelLeast) return;
    final sizing = HardwareKeyboard.instance.isControlPressed;
    if (!sizing && !widget.look.paged) return;
    final last = _lastWheel;
    if (last != null && event.timeStamp - last < _wheelRest) return;
    _lastWheel = event.timeStamp;
    if (sizing) return widget.onSize(by > 0 ? -1 : 1);
    widget.onTurn(by > 0 ? 1 : -1);
  }

  void _touch(PointerDownEvent event) {
    _fingers.add(event.pointer);
    _crowded = _fingers.length > 1;
  }

  void _leave(PointerEvent event) => _fingers.remove(event.pointer);

  void _tap(TapUpDetails details) {
    if (_crowded) return;
    final place = details.globalPosition.dx / MediaQuery.sizeOf(context).width;
    if (!widget.look.paged || (place > _edge && place < 1 - _edge)) {
      return widget.onMiddle();
    }
    widget.onTurn(_toward(place > 0.5 ? 1 : -1));
  }

  @override
  Widget build(BuildContext context) => Focus(
    focusNode: _node,
    autofocus: true,
    onKeyEvent: _hear,
    child: Listener(
      onPointerSignal: _wheel,
      onPointerDown: _touch,
      onPointerUp: _leave,
      onPointerCancel: _leave,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: _tap,
        child: widget.child,
      ),
    ),
  );
}

class WheelUnlessSizing extends ScrollPhysics {
  const WheelUnlessSizing({super.parent});

  @override
  WheelUnlessSizing applyTo(ScrollPhysics? ancestor) =>
      WheelUnlessSizing(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      !HardwareKeyboard.instance.isControlPressed &&
      super.shouldAcceptUserOffset(position);
}
