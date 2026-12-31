import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/routes.dart';
import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'pressable.dart';

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding:
          ScreenRoom.of(context).sides +
          const EdgeInsets.only(top: 20, bottom: Spacing.md),
      child: Row(
        spacing: Spacing.md,
        children: [
          Pressable(
            onTap: () =>
                context.canPop() ? context.pop() : context.go(Routes.home),
            label: 'Kembali',
            child: Container(
              width: Sizes.touchTarget,
              height: Sizes.touchTarget,
              decoration: BoxDecoration(
                color: scheme.secondary,
                shape: BoxShape.circle,
              ),
              child: Icon(AppIcons.back, size: 24, color: scheme.foreground),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.headline.copyWith(
                  color: scheme.foreground,
                ),
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
