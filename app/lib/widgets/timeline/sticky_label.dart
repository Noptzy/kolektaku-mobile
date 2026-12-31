import 'package:flutter/widgets.dart';

class StickyLabel extends StatelessWidget {
  const StickyLabel({
    super.key,
    required this.rest,
    required this.below,
    required this.edge,
    required this.label,
  });

  final double rest;
  final double below;
  final double edge;
  final Widget label;

  @override
  Widget build(BuildContext context) => Flow(
    clipBehavior: Clip.none,
    delegate: _StickyDelegate(
      scrollable: Scrollable.of(context),
      row: context,
      rest: rest,
      below: below,
      edge: edge,
    ),
    children: [label],
  );
}

class _StickyDelegate extends FlowDelegate {
  _StickyDelegate({
    required this.scrollable,
    required this.row,
    required this.rest,
    required this.below,
    required this.edge,
  }) : super(repaint: scrollable.position);

  final ScrollableState scrollable;
  final BuildContext row;
  final double rest;
  final double below;
  final double edge;

  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints constraints) =>
      BoxConstraints(maxWidth: constraints.maxWidth);

  @override
  void paintChildren(FlowPaintingContext context) {
    final view = scrollable.context.findRenderObject();
    final own = row.findRenderObject();
    var place = rest;
    if (view is RenderBox && own is RenderBox && own.attached) {
      final top = own.localToGlobal(Offset.zero, ancestor: view).dy;
      final height = context.getChildSize(0)?.height ?? 0;
      final lowest = context.size.height - below - height;
      place = (edge - top).clamp(rest, lowest < rest ? rest : lowest);
    }
    context.paintChild(0, transform: Matrix4.translationValues(0, place, 0));
  }

  @override
  bool shouldRepaint(_StickyDelegate old) =>
      old.scrollable != scrollable ||
      old.rest != rest ||
      old.below != below ||
      old.edge != edge;
}
