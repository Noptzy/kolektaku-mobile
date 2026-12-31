import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import 'search_bar_icon.dart';

const _badgeSize = 18.0;

String filterButtonLabel(int count) =>
    count == 0 ? 'Filter' : 'Filter ($count)';

class SearchFilterButton extends StatelessWidget {
  const SearchFilterButton({
    super.key,
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final active = count > 0;
    return Stack(
      children: [
        SearchBarIcon(
          icon: LucideIcons.slidersHorizontal,
          label: filterButtonLabel(count),
          color: active ? scheme.primary : null,
          onTap: onTap,
        ),
        if (active)
          Positioned(
            top: 4,
            right: 4,
            child: IgnorePointer(
              child: ExcludeSemantics(child: _Badge(count: count)),
            ),
          ),
      ],
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(color: scheme.primary, shape: BoxShape.circle),
      child: SizedBox.square(
        dimension: _badgeSize,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$count',
            key: const Key('filter-badge'),
            style: theme.textTheme.badge.copyWith(
              color: scheme.primaryForeground,
            ),
          ),
        ),
      ),
    );
  }
}
