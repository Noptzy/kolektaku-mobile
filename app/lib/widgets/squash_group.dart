import 'package:flutter/widgets.dart';

import 'squash_motion.dart';
import 'squash_painter.dart';

export 'squash_painter.dart' show SquashLook;

typedef SquashMark = Widget Function(int index, Widget child);

class SquashGroup extends StatefulWidget {
  const SquashGroup({
    super.key,
    required this.count,
    required this.selected,
    required this.look,
    required this.builder,
  });

  final int count;
  final int selected;
  final SquashLook look;
  final Widget Function(SquashMark mark) builder;

  @override
  State<SquashGroup> createState() => _SquashGroupState();
}

class _SquashGroupState extends State<SquashGroup>
    with SingleTickerProviderStateMixin {
  final GlobalKey _canvas = GlobalKey();
  final SquashPlace _place = SquashPlace();
  late List<GlobalKey> _marks = _newMarks();
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: squashDuration,
    value: 1,
  );

  List<GlobalKey> _newMarks() =>
      List.generate(widget.count, (_) => GlobalKey(), growable: false);

  @override
  void didUpdateWidget(SquashGroup old) {
    super.didUpdateWidget(old);
    if (widget.count != old.count) {
      _marks = _newMarks();
      _motion.value = 1;
      return;
    }
    if (widget.selected == old.selected) return;
    _place.from = _place.shown;
    if (_place.from == null || MediaQuery.disableAnimationsOf(context)) {
      _motion.value = 1;
      return;
    }
    _motion.forward(from: 0);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      key: _canvas,
      painter: SquashPainter(
        canvasKey: _canvas,
        marks: _marks,
        selected: widget.selected,
        look: widget.look,
        place: _place,
        motion: _motion,
      ),
      child: widget.builder(
        (index, child) => KeyedSubtree(key: _marks[index], child: child),
      ),
    );
  }
}
