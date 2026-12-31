import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';

class ToastPlace extends StatelessWidget {
  const ToastPlace({super.key, required this.child});

  final Widget child;

  ShadThemeData _aboveDock(ShadThemeData theme, double systemBottom) {
    final place = ShadToastTheme(
      offset: Offset(
        Spacing.screenGutter,
        DockMetrics.bottomOffset(systemBottom) +
            DockMetrics.height +
            Spacing.md,
      ),
    );
    return theme.copyWith(
      primaryToastTheme: theme.primaryToastTheme.merge(place),
      destructiveToastTheme: theme.destructiveToastTheme.merge(place),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final systemBottom = MediaQuery.paddingOf(context).bottom;
    return ShadTheme(
      data: ScreenRoom.of(context).wide
          ? theme
          : _aboveDock(theme, systemBottom),
      child: child,
    );
  }
}
