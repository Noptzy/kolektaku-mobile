import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

const _touchHeight = 40.0;
const _track = 8.0;
const _gap = 7.0;
const _thumb = Size(4, 24);
const _restAlpha = 0.24;

class ReaderRange extends StatefulWidget {
  const ReaderRange({
    super.key,
    required this.page,
    required this.total,
    required this.onSeek,
    this.said,
  });

  final String Function(int page)? said;

  final int page;
  final int total;
  final ValueChanged<int> onSeek;

  @override
  State<ReaderRange> createState() => _ReaderRangeState();
}

class _ReaderRangeState extends State<ReaderRange> {
  int? _held;
  bool _focused = false;

  int get _last => widget.total - 1;

  int get _shown => _held ?? widget.page;

  double get _share => _last <= 0 ? 1 : (_shown / _last).clamp(0.0, 1.0);

  void _follow(Offset at) {
    final width = (context.findRenderObject()! as RenderBox).size.width;
    final share = (at.dx - _thumb.width / 2) / (width - _thumb.width);
    _go((share.clamp(0.0, 1.0) * _last).round(), held: true);
  }

  void _go(int page, {bool held = false}) {
    final next = page.clamp(0, _last);
    if (next != _shown) widget.onSeek(next);
    if (held) setState(() => _held = next);
  }

  void _drop() => setState(() => _held = null);

  KeyEventResult _hear(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final step = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowRight || LogicalKeyboardKey.arrowUp => 1,
      LogicalKeyboardKey.arrowLeft || LogicalKeyboardKey.arrowDown => -1,
      _ => null,
    };
    if (step == null) return KeyEventResult.ignored;
    _go(_shown + step);
    return KeyEventResult.handled;
  }

  String _said(int page) {
    final at = page.clamp(0, _last);
    return widget.said?.call(at) ?? 'Halaman ${at + 1} dari ${widget.total}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      slider: true,
      label: 'Posisi baca',
      value: _said(_shown),
      increasedValue: _said(_shown + 1),
      decreasedValue: _said(_shown - 1),
      onIncrease: () => _go(_shown + 1),
      onDecrease: () => _go(_shown - 1),
      child: Focus(
        onKeyEvent: _hear,
        onFocusChange: (focused) => setState(() => _focused = focused),
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => _follow(details.localPosition),
            onTapUp: (_) => _drop(),
            onTapCancel: _drop,
            onHorizontalDragStart: (details) => _follow(details.localPosition),
            onHorizontalDragUpdate: (details) => _follow(details.localPosition),
            onHorizontalDragEnd: (_) => _drop(),
            onHorizontalDragCancel: _drop,
            child: CustomPaint(
              size: const Size(double.infinity, _touchHeight),
              painter: _RangePainter(
                share: _share,
                done: scheme.primary,
                rest: scheme.foreground.withValues(alpha: _restAlpha),
                ring: _focused ? scheme.foreground : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RangePainter extends CustomPainter {
  const _RangePainter({
    required this.share,
    required this.done,
    required this.rest,
    required this.ring,
  });

  final double share;
  final Color done;
  final Color rest;
  final Color? ring;

  void _bar(Canvas canvas, double from, double to, double middle, Color ink) {
    if (to <= from) return;
    canvas.drawRRect(
      RRect.fromLTRBR(
        from,
        middle - _track / 2,
        to,
        middle + _track / 2,
        const Radius.circular(_track / 2),
      ),
      Paint()..color = ink,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.height / 2;
    final at = _thumb.width / 2 + share * (size.width - _thumb.width);
    _bar(canvas, 0, at - _gap, middle, done);
    _bar(canvas, at + _gap, size.width, middle, rest);
    final thumb = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(at, middle),
        width: _thumb.width,
        height: _thumb.height,
      ),
      const Radius.circular(2),
    );
    canvas.drawRRect(thumb, Paint()..color = done);
    final edge = ring;
    if (edge == null) return;
    canvas.drawRRect(
      thumb.inflate(4),
      Paint()
        ..color = edge
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_RangePainter old) =>
      old.share != share ||
      old.done != done ||
      old.rest != rest ||
      old.ring != ring;
}
