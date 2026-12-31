import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import 'bar_flight.dart';
import 'busy_ring.dart';
import 'dock_item.dart';
import 'dock_row.dart';
import 'glass_surface.dart';

export 'dock_item.dart' show BottomDestination;

const _noMark = Color(0x00000000);

class FloatingDock extends StatefulWidget implements BarFace {
  const FloatingDock({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    this.busy = false,
  });

  final List<BottomDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final bool busy;

  @override
  Widget bare(BuildContext context) => DockRow(
    destinations: destinations,
    currentIndex: currentIndex,
    onSelected: onSelected,
    markColor: _noMark,
  );

  @override
  Rect markIn(BuildContext context, Size size) {
    final slots = DockRow.slotsIn(
      context,
      size.width,
      destinations,
      currentIndex,
    );
    return Rect.fromLTWH(
      DockMetrics.itemPadding + currentIndex * slots.rest,
      DockMetrics.itemPadding,
      slots.active,
      size.height - 2 * DockMetrics.itemPadding,
    );
  }

  @override
  State<FloatingDock> createState() => _FloatingDockState();
}

class _FloatingDockState extends State<FloatingDock> {
  bool _moved = false;

  @override
  void didUpdateWidget(FloatingDock old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) _moved = true;
  }

  @override
  Widget build(BuildContext context) => BusyRing(
    busy: widget.busy,
    radius: DockMetrics.radius,
    child: GlassSurface(
      radius: BorderRadius.circular(DockMetrics.radius),
      child: DockRow(
        destinations: widget.destinations,
        currentIndex: widget.currentIndex,
        onSelected: widget.onSelected,
        markColor: ShadTheme.of(context).colorScheme.primary,
        moved: _moved,
      ),
    ),
  );
}
