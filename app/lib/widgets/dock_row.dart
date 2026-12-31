import 'package:flutter/widgets.dart';

import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'dock_item.dart';
import 'dock_label.dart';
import 'dock_slots.dart';
import 'squash_group.dart';

const _slide = Duration(milliseconds: 380);

class DockRow extends StatelessWidget {
  const DockRow({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
    required this.markColor,
    this.moved = false,
  });

  final List<BottomDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;
  final Color markColor;
  final bool moved;

  static DockSlots slotsIn(
    BuildContext context,
    double width,
    List<BottomDestination> destinations,
    int currentIndex,
  ) => dockSlots(
    room: width - 2 * DockMetrics.itemPadding,
    count: destinations.length,
    label: dockLabelWidth(context, destinations[currentIndex].label),
  );

  @override
  Widget build(BuildContext context) => SizedBox(
    height: DockMetrics.height,
    child: LayoutBuilder(
      builder: (context, box) {
        final slots = slotsIn(
          context,
          box.maxWidth,
          destinations,
          currentIndex,
        );
        return Padding(
          padding: const EdgeInsets.all(DockMetrics.itemPadding),
          child: SquashGroup(
            count: destinations.length,
            selected: currentIndex,
            look: SquashLook(color: markColor),
            builder: (mark) => Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, destination) in destinations.indexed)
                  mark(index, _item(index, destination, slots)),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _item(int index, BottomDestination destination, DockSlots slots) {
    final selected = index == currentIndex;
    final center = dockIconCenter(slots, index, currentIndex);
    return SizedBox(
      width: selected ? slots.active : slots.rest,
      child: DockItem(
        destination: destination,
        selected: selected,
        radius: DockMetrics.radius,
        onTap: () => onSelected(index),
        layout: (icon) => Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.centerLeft,
          children: [
            Positioned(
              left: selected ? slots.lead : (slots.rest - dockIconSize) / 2,
              child: _Slid(center: center, child: icon),
            ),
            if (selected)
              Positioned(
                left: slots.lead + dockIconSize + dockLabelGap,
                child: DockLabel(destination.label, arrives: moved),
              ),
          ],
        ),
      ),
    );
  }
}

class _Slid extends StatelessWidget {
  const _Slid({required this.center, required this.child});

  final double center;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: center),
    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : _slide,
    curve: Motion.out,
    builder: (context, now, child) =>
        Transform.translate(offset: Offset(now - center, 0), child: child),
    child: child,
  );
}
