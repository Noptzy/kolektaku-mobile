import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'busy_ring.dart';
import 'dock_item.dart';
import 'glass_surface.dart';
import 'rail_name.dart';
import 'squash_group.dart';

const _padding = 6.0;
const _outer = 28.0;
const _inner = 22.0;
const _itemHeight = 52.0;

class SideRail extends StatefulWidget {
  const SideRail({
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
  State<SideRail> createState() => _SideRailState();
}

class _SideRailState extends State<SideRail> {
  int? _pointed;

  void _point(int index, bool on) {
    if (on) {
      setState(() => _pointed = index);
    } else if (_pointed == index) {
      setState(() => _pointed = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        BusyRing(
          busy: widget.busy,
          radius: _outer,
          child: GlassSurface(
            radius: BorderRadius.circular(_outer),
            child: SizedBox(
              width: DockMetrics.railPlate,
              child: Padding(
                padding: const EdgeInsets.all(_padding),
                child: SquashGroup(
                  count: widget.destinations.length,
                  selected: widget.currentIndex,
                  look: SquashLook(color: scheme.primary, radius: _inner),
                  builder: (mark) => Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: Spacing.xs,
                    children: [
                      for (final (index, destination)
                          in widget.destinations.indexed)
                        mark(index, _item(index, destination)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        for (final (index, destination) in widget.destinations.indexed)
          Positioned(
            left: DockMetrics.railPlate + Spacing.sm,
            top: _padding + index * (_itemHeight + Spacing.xs),
            height: _itemHeight,
            child: RailName(destination.label, shown: _pointed == index),
          ),
      ],
    );
  }

  Widget _item(int index, BottomDestination destination) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onFocusChange: (on) => _point(index, on),
    child: MouseRegion(
      onEnter: (_) => _point(index, true),
      onExit: (_) => _point(index, false),
      child: SizedBox(
        height: _itemHeight,
        child: DockItem(
          destination: destination,
          selected: index == widget.currentIndex,
          radius: _inner,
          onTap: () => widget.onSelected(index),
        ),
      ),
    ),
  );
}

class RailPlace extends StatelessWidget {
  const RailPlace({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Positioned(
    left: DockMetrics.railLeft,
    top: 0,
    bottom: 0,
    width: DockMetrics.railWidth,
    child: Center(child: child),
  );
}
