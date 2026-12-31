import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/loop_clock.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'clock_format.dart';
import 'playback_engine.dart';
import 'seek_bubble.dart';
import 'seek_painter.dart';
import 'skip_logic.dart';

const skipMarkColor = Color(0xFF4DD0E1);
const seekHeight = 32.0;
const _settle = Duration(milliseconds: 260);

class SeekBar extends StatefulWidget {
  const SeekBar({
    super.key,
    required this.snapshot,
    required this.onSeek,
    this.onScrub,
    this.skips,
    this.waiting,
    this.awake = true,
  });

  final ValueListenable<PlaybackSnapshot> snapshot;
  final ValueChanged<double> onSeek;
  final VoidCallback? onScrub;
  final ValueListenable<List<SkipDto>>? skips;
  final ValueListenable<bool>? waiting;
  final bool awake;

  @override
  State<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends State<SeekBar> with SingleTickerProviderStateMixin {
  late final AnimationController _wave = AnimationController(
    vsync: this,
    duration: _settle,
  );
  final LoopClock _flow = LoopClock(waveTime);
  double? _drag;
  double? _hover;

  @override
  void initState() {
    super.initState();
    _listen(widget);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _follow();
  }

  @override
  void didUpdateWidget(SeekBar old) {
    super.didUpdateWidget(old);
    _ignore(old);
    _listen(widget);
    _follow();
  }

  @override
  void dispose() {
    _ignore(widget);
    _wave.dispose();
    _flow.dispose();
    super.dispose();
  }

  void _listen(SeekBar bar) {
    bar.snapshot.addListener(_follow);
    bar.waiting?.addListener(_follow);
  }

  void _ignore(SeekBar bar) {
    bar.snapshot.removeListener(_follow);
    bar.waiting?.removeListener(_follow);
  }

  bool get _loading =>
      widget.snapshot.value.buffering || (widget.waiting?.value ?? false);

  void _follow() {
    final before = _flow.running;
    _flow.follow(context, wanted: widget.awake && _loading);
    if (_flow.running == before) return;
    _flow.running ? _wave.forward() : _wave.reverse();
  }

  double _fractionAt(double dx, double width) =>
      width <= 0 ? 0 : (dx / width).clamp(0.0, 1.0);

  void _dragTo(double dx, double width) {
    setState(() => _drag = _fractionAt(dx, width));
    widget.onScrub?.call();
  }

  void _finishDrag() {
    final target = _drag;
    setState(() => _drag = null);
    if (target != null) widget.onSeek(target);
  }

  Widget _line(BuildContext context, Widget? child) {
    final snapshot = widget.snapshot.value;
    return CustomPaint(
      painter: SeekPainter(
        fraction: _drag ?? snapshot.fraction,
        loaded: snapshot.loadedFraction,
        marks: skipFractions(
          widget.skips?.value ?? const <SkipDto>[],
          snapshot.duration,
        ),
        dragging: _drag != null,
        playedColor: ShadTheme.of(context).colorScheme.primary,
        markColor: skipMarkColor,
        wave: _wave,
        flow: _flow,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      final told = _drag ?? _hover;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            onHover: (event) => setState(
              () => _hover = _fractionAt(event.localPosition.dx, width),
            ),
            onExit: (_) => setState(() => _hover = null),
            child: _touch(width),
          ),
          if (told != null) _bubble(told, width),
        ],
      );
    },
  );

  Widget _touch(double width) => GestureDetector(
    key: const Key('seek-bar'),
    behavior: HitTestBehavior.opaque,
    onTapUp: (details) =>
        widget.onSeek(_fractionAt(details.localPosition.dx, width)),
    onHorizontalDragStart: (details) =>
        _dragTo(details.localPosition.dx, width),
    onHorizontalDragUpdate: (details) =>
        _dragTo(details.localPosition.dx, width),
    onHorizontalDragEnd: (details) => _finishDrag(),
    onHorizontalDragCancel: () => setState(() => _drag = null),
    child: SizedBox(
      height: seekHeight,
      width: double.infinity,
      child: RepaintBoundary(
        child: ListenableBuilder(
          listenable: Listenable.merge([widget.snapshot, ?widget.skips]),
          builder: (context, child) => Semantics(
            label: 'Posisi video',
            slider: true,
            value: clockPair(widget.snapshot.value),
            child: _line(context, child),
          ),
        ),
      ),
    ),
  );

  Widget _bubble(double fraction, double width) {
    final snapshot = widget.snapshot.value;
    return SeekBubble(
      target: snapshot.duration * fraction,
      current: _drag == null ? null : snapshot.position,
      thumbX: width * fraction,
    );
  }
}
