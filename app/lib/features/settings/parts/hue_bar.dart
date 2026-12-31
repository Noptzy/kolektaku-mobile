import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../hue_slider.dart' show hueTrackGradientColors;

const _track = 24.0;
const _thumbWidth = 12.0;
const _thumbHeight = 40.0;
const _step = 10.0;

class HueBar extends StatefulWidget {
  const HueBar({
    super.key,
    required this.hue,
    required this.onChanged,
    required this.onDone,
  });

  final double hue;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onDone;

  @override
  State<HueBar> createState() => _HueBarState();
}

class _HueBarState extends State<HueBar> {
  double? _held;

  double get _hue => _held ?? widget.hue;

  void _follow(Offset at) {
    final width = (context.findRenderObject()! as RenderBox).size.width;
    final share = (at.dx - _thumbWidth / 2) / (width - _thumbWidth);
    setState(() => _held = share.clamp(0.0, 1.0) * 359);
    widget.onChanged(_held!);
  }

  void _finish() {
    final chosen = _held;
    if (chosen == null) return;
    widget.onDone(chosen);
    setState(() => _held = null);
  }

  void _nudge(double by) => widget.onDone((widget.hue + by) % 360);

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      slider: true,
      label: 'Warna sendiri',
      value: '${_hue.round()}',
      increasedValue: '${(_hue + _step).round() % 360}',
      decreasedValue: '${(_hue - _step).round() % 360}',
      onIncrease: () => _nudge(_step),
      onDecrease: () => _nudge(-_step),
      child: GestureDetector(
        key: const Key('hue-bar'),
        behavior: HitTestBehavior.opaque,
        onTapDown: (details) => _follow(details.localPosition),
        onTapUp: (_) => _finish(),
        onHorizontalDragStart: (details) => _follow(details.localPosition),
        onHorizontalDragUpdate: (details) => _follow(details.localPosition),
        onHorizontalDragEnd: (_) => _finish(),
        onHorizontalDragCancel: _finish,
        child: SizedBox(
          height: 48,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                height: _track,
                decoration: ShapeDecoration(
                  shape: const StadiumBorder(),
                  gradient: LinearGradient(colors: hueTrackGradientColors),
                ),
              ),
              Align(
                alignment: Alignment((_hue / 359).clamp(0, 1) * 2 - 1, 0),
                child: Container(
                  width: _thumbWidth,
                  height: _thumbHeight,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: scheme.card,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.foreground,
                      borderRadius: BorderRadius.circular(5),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
