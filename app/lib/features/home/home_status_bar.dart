import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import 'home_view.dart';
import 'resume_labels.dart';

String updatedLabel(DateTime now, BigInt fetchedAtSecs) {
  final ago = agoLabel(now, fetchedAtSecs);
  return 'Diperbarui ${ago[0].toLowerCase()}${ago.substring(1)}';
}

bool showsUpdatedLabel(HomeView view) =>
    !view.loading && view.failure != null && view.hasCards && view.stale;

class HomeStatusBar extends StatelessWidget {
  const HomeStatusBar({super.key, required this.views, required this.now});

  final List<HomeView> views;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final inset = MediaQuery.paddingOf(context).top;
    final offline = views.where(showsUpdatedLabel);
    final oldest = offline
        .map((view) => view.oldestFetchSecs)
        .whereType<BigInt>()
        .fold<BigInt?>(null, (min, at) => min == null || at < min ? at : min);
    if (oldest == null) return const SizedBox.shrink();
    final theme = ShadTheme.of(context);
    final room = ScreenRoom.of(context);
    return Container(
      alignment: room.wide ? Alignment.topRight : Alignment.topLeft,
      padding: room.sides.copyWith(top: inset + Spacing.sm),
      child: Text(
        updatedLabel(now, oldest),
        key: const Key('home-updated'),
        style: theme.textTheme.muted,
      ),
    );
  }
}
