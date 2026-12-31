import 'package:flutter/widgets.dart';

import '../core/theme/kolektaku_tokens.dart';
import 'laid_out.dart';
import 'squash_group.dart';

class SlideStrip extends StatefulWidget {
  const SlideStrip({
    super.key,
    required this.count,
    required this.selected,
    required this.look,
    required this.itemBuilder,
    this.top = 0,
    this.sides,
  });

  final int count;
  final int selected;
  final SquashLook look;
  final Widget Function(int index) itemBuilder;
  final double top;
  final EdgeInsets? sides;

  @override
  State<SlideStrip> createState() => _SlideStripState();
}

class _SlideStripState extends State<SlideStrip> {
  final GlobalKey _chosen = GlobalKey();

  @override
  void initState() {
    super.initState();
    _center(Duration.zero);
  }

  @override
  void didUpdateWidget(SlideStrip old) {
    super.didUpdateWidget(old);
    if (old.count != widget.count) {
      _center(Duration.zero);
    } else if (old.selected != widget.selected) {
      _center(Motion.regular);
    }
  }

  void _center(Duration duration) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final chosen = _chosen.currentContext;
      if (!mounted || chosen == null) return;
      if (!isLaidOut(chosen)) return _center(Duration.zero);
      Scrollable.of(chosen).position.ensureVisible(
        chosen.findRenderObject()!,
        alignment: 0.5,
        duration: duration,
        curve: Curves.easeOutCubic,
      );
    });
  }

  Widget _item(int index) {
    final item = widget.itemBuilder(index);
    return index == widget.selected
        ? KeyedSubtree(key: _chosen, child: item)
        : item;
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding:
          (widget.sides ??
                  const EdgeInsets.symmetric(horizontal: Spacing.screenGutter))
              .copyWith(top: widget.top),
      child: SquashGroup(
        count: widget.count,
        selected: widget.selected,
        look: widget.look,
        builder: (mark) => Row(
          spacing: Spacing.sm,
          children: [
            for (var index = 0; index < widget.count; index++)
              mark(index, _item(index)),
          ],
        ),
      ),
    );
  }
}
