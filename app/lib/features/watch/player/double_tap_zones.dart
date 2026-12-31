import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/widgets.dart';

import 'hold_badge.dart';
import 'skip_feedback.dart';
import 'tap_gesture_logic.dart';

const sideShare = 0.38;

class DoubleTapZones extends StatefulWidget {
  const DoubleTapZones({
    super.key,
    required this.onSkip,
    required this.onTap,
    required this.onTogglePlay,
    required this.onHold,
    required this.step,
    this.onFullscreen,
  });

  final ValueChanged<Duration> onSkip;
  final VoidCallback onTap;
  final VoidCallback onTogglePlay;
  final ValueChanged<bool> onHold;
  final VoidCallback? onFullscreen;
  final Duration step;

  @override
  State<DoubleTapZones> createState() => _DoubleTapZonesState();
}

class _DoubleTapZonesState extends State<DoubleTapZones> {
  late final TapGestureLogic _logic;
  late final ClickLogic _clicks = ClickLogic(
    onClick: () => widget.onTogglePlay(),
    onDouble: () => widget.onFullscreen?.call(),
  );
  final ValueNotifier<SkipBurst?> _burst = ValueNotifier(null);
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    _logic = TapGestureLogic(
      onSingleTap: () => widget.onTap(),
      onCenterDouble: () => widget.onTogglePlay(),
      onSkip: _skipped,
      onSkipEnd: () => _burst.value = null,
      onHoldStart: () => _hold(true),
      onHoldEnd: () => _hold(false),
    );
  }

  @override
  void dispose() {
    _logic.dispose();
    _burst.dispose();
    super.dispose();
  }

  void _skipped(TapZone zone, int count) {
    final direction = zone == TapZone.back ? -1 : 1;
    widget.onSkip(widget.step * direction);
    _burst.value = SkipBurst(
      zone: zone,
      seconds: widget.step.inSeconds * count,
    );
  }

  void _hold(bool value) {
    if (!mounted) return;
    setState(() => _holding = value);
    widget.onHold(value);
  }

  TapZone _zoneAt(double dx, double width) {
    if (width <= 0) return TapZone.center;
    final share = dx / width;
    if (share < sideShare) return TapZone.back;
    if (share > 1 - sideShare) return TapZone.forward;
    return TapZone.center;
  }

  void _down(PointerDownEvent event, double width) {
    if (event.kind == PointerDeviceKind.mouse) {
      _clicks.down(event.buttons, event.localPosition);
    } else {
      _logic.down(_zoneAt(event.localPosition.dx, width), event.localPosition);
    }
  }

  void _up(PointerUpEvent event) => event.kind == PointerDeviceKind.mouse
      ? _clicks.up(event.timeStamp, event.localPosition)
      : _logic.up();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (event) => _down(event, box.maxWidth),
      onPointerMove: (event) => _logic.move(event.localPosition),
      onPointerUp: _up,
      onPointerCancel: (event) => _logic.cancel(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (final (key, zone, side) in const [
            ('zone-back', TapZone.back, Alignment.centerLeft),
            ('zone-forward', TapZone.forward, Alignment.centerRight),
          ])
            Align(
              alignment: side,
              child: FractionallySizedBox(
                key: Key(key),
                widthFactor: sideShare,
                heightFactor: 1,
                child: SkipFeedback(zone: zone, burst: _burst),
              ),
            ),
          HoldBadge(shown: _holding),
        ],
      ),
    ),
  );
}
