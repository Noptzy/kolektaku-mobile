import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/routes.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../search/search_filter_button.dart';

class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    required this.filterCount,
    required this.onFilter,
  });

  final int filterCount;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.md,
        Spacing.sm,
        Spacing.sm,
      ),
      child: Row(
        children: [
          Expanded(child: Text('Koleksiku', style: theme.textTheme.h3)),
          SearchFilterButton(
            key: const Key('open-filters'),
            count: filterCount,
            onTap: onFilter,
          ),
          ShadIconButton.ghost(
            key: const Key('open-settings'),
            icon: const Icon(LucideIcons.settings),
            onPressed: () => context.go(Routes.settings),
          ),
        ],
      ),
    );
  }
}
