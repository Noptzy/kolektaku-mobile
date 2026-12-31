import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/destinations.dart';
import '../core/theme/glass_tokens.dart';
import '../core/theme/kolektaku_theme.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import '../data/providers/scroll_providers.dart';
import '../data/providers/shell_hue_provider.dart';
import '../features/downloads/download_fab.dart';
import 'bar_flight.dart';
import 'dock_inset.dart';
import 'floating_dock.dart';
import 'glass_budget.dart';
import 'shell_busy.dart';
import 'side_rail.dart';

export '../core/destinations.dart' show appDestinations;

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _select(WidgetRef ref, int index) {
    final again = index == shell.currentIndex;
    if (again && index == 0) {
      ref.read(homeScrollToTopProvider.notifier).request();
    }
    shell.goBranch(index, initialLocation: again);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onHome = shell.currentIndex == 0;
    return PopScope(
      canPop: onHome,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) shell.goBranch(0);
      },
      child: GlassBudgetHost(
        child: TitleTones(
          hue: onHome ? ref.watch(homeHueProvider) : null,
          child: _ShellFrame(
            shell: shell,
            busy: ref.watch(
              shellBusyProvider(appDestinations[shell.currentIndex].path),
            ),
            onSelected: (index) => _select(ref, index),
          ),
        ),
      ),
    );
  }
}

class _ShellFrame extends StatelessWidget {
  const _ShellFrame({
    required this.shell,
    required this.busy,
    required this.onSelected,
  });

  final StatefulNavigationShell shell;
  final bool busy;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final room = ScreenRoom.of(context);
    final systemBottom = MediaQuery.paddingOf(context).bottom;
    final clearance = room.wide
        ? DockMetrics.railClearance + systemBottom
        : DockMetrics.clearance(systemBottom);
    return ColoredBox(
      color: ShadTheme.of(context).colorScheme.background,
      child: Stack(
        children: [
          Positioned.fill(
            key: const Key('shell-content'),
            child: SafeArea(
              top: shell.currentIndex != 0,
              bottom: false,
              child: DockInset(clearance: clearance, child: shell),
            ),
          ),
          Positioned(
            right: room.right,
            bottom: room.wide
                ? Spacing.xl
                : clearance - DockMetrics.contentGap + Spacing.md,
            child: const DownloadFab(),
          ),
          if (room.wide)
            RailPlace(
              child: SideRail(
                destinations: appDestinations,
                currentIndex: shell.currentIndex,
                onSelected: onSelected,
                busy: busy,
              ),
            )
          else
            Positioned(
              left: DockMetrics.sideInset,
              right: DockMetrics.sideInset,
              bottom: DockMetrics.bottomOffset(systemBottom),
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: DockMetrics.maxWidth,
                  ),
                  child: BarHero(
                    child: FloatingDock(
                      destinations: appDestinations,
                      currentIndex: shell.currentIndex,
                      onSelected: onSelected,
                      busy: busy,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
