import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/app_icons.dart';
import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/pressable.dart';
import '../../widgets/section_box.dart';
import '../../widgets/text_action.dart';

const _height = 40.0;

class RecentSearches extends StatelessWidget {
  const RecentSearches({
    super.key,
    required this.recent,
    required this.onPick,
    required this.onClear,
  });

  final List<String> recent;
  final ValueChanged<String> onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return SectionBox(
      title: 'Pencarian terakhir',
      tools: [TextAction(label: 'Hapus semua', onTap: onClear)],
      child: Wrap(
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          for (final query in recent)
            _Recent(query: query, onTap: () => onPick(query)),
        ],
      ),
    );
  }
}

class _Recent extends StatelessWidget {
  const _Recent({required this.query, required this.onTap});

  final String query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onTap: onTap,
      label: query,
      child: ExcludeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: _height),
          padding: const EdgeInsets.symmetric(horizontal: Spacing.lg),
          decoration: BoxDecoration(
            color: scheme.secondary,
            borderRadius: Radii.chipShape,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: Spacing.sm,
            children: [
              Icon(AppIcons.history, size: 18, color: scheme.mutedForeground),
              Flexible(
                child: Text(
                  query,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.body.copyWith(
                    color: scheme.foreground,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
