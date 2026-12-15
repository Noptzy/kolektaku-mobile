import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import 'home_view.dart';
import 'resume_labels.dart';

const _barHeight = 2.0;
const _stillShare = 0.35;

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
    if (views.any((view) => view.refreshing)) {
      final still = MediaQuery.disableAnimationsOf(context);
      return Padding(
        padding: EdgeInsets.only(top: inset),
        child: ShadProgress(
          key: const Key('home-refreshing'),
          value: still ? _stillShare : null,
          minHeight: _barHeight,
        ),
      );
    }
    final offline = views.where(showsUpdatedLabel);
    final oldest = offline
        .map((view) => view.oldestFetchSecs)
        .whereType<BigInt>()
        .fold<BigInt?>(null, (min, at) => min == null || at < min ? at : min);
    if (oldest == null) return const SizedBox.shrink();
    final theme = ShadTheme.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        inset + Spacing.sm,
        Spacing.screenGutter,
        0,
      ),
      child: Text(
        updatedLabel(now, oldest),
        key: const Key('home-updated'),
        style: theme.textTheme.muted,
      ),
    );
  }
}
