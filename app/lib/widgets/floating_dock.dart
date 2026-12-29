import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_tokens.dart';
import 'glass_surface.dart';
import 'pop_icon.dart';
import 'pressable.dart';
import 'squash_group.dart';

const _fillAlpha = 0.26;
const _ringAlpha = 0.36;
const _radius = 26.0;

class BottomDestination {
  const BottomDestination({
    required this.label,
    required this.icon,
    this.spin = false,
  });

  final String label;
  final IconData icon;
  final bool spin;
}

class FloatingDock extends StatelessWidget {
  const FloatingDock({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<BottomDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final primary = ShadTheme.of(context).colorScheme.primary;
    return GlassSurface(
      radius: BorderRadius.circular(DockMetrics.radius),
      child: SizedBox(
        height: DockMetrics.height,
        child: Padding(
          padding: const EdgeInsets.all(DockMetrics.itemPadding),
          child: SquashGroup(
            count: destinations.length,
            selected: currentIndex,
            look: SquashLook(
              color: primary.withValues(alpha: _fillAlpha),
              ring: primary.withValues(alpha: _ringAlpha),
              radius: _radius,
            ),
            builder: (mark) => Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, destination) in destinations.indexed)
                  Expanded(
                    child: mark(
                      index,
                      _Item(
                        destination: destination,
                        selected: index == currentIndex,
                        onTap: () => onSelected(index),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final BottomDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.foreground.withValues(alpha: 0.78);
    return Pressable(
      onTap: onTap,
      selected: selected,
      minSize: Sizes.touchTarget,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          PopIcon(
            icon: destination.icon,
            color: color,
            selected: selected,
            spin: destination.spin,
          ),
          const SizedBox(height: Spacing.xs),
          Text(
            destination.label,
            maxLines: 1,
            style: theme.textTheme.small.copyWith(
              color: color,
              fontSize: 11.5,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
