import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import 'player/player_overlays.dart';
import 'player/player_session.dart';

class TorrentNotice extends StatelessWidget {
  const TorrentNotice({super.key, required this.notice, this.session});

  final ValueNotifier<String?> notice;
  final PlayerSession? session;

  @override
  Widget build(BuildContext context) {
    final waiting = session?.waiting ?? ValueNotifier(false);
    return ListenableBuilder(
      listenable: Listenable.merge([notice, waiting]),
      builder: (context, _) {
        final text =
            notice.value ?? (waiting.value ? session?.plan.notice : null);
        if (text == null) return const SizedBox.shrink();
        final theme = ShadTheme.of(context);
        return Align(
          alignment: Alignment.topCenter,
          child: Container(
            key: const Key('torrent-notice'),
            margin: const EdgeInsets.fromLTRB(
              Spacing.md,
              belowPlayerTitle,
              Spacing.md,
              0,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.md,
              vertical: Spacing.sm,
            ),
            decoration: BoxDecoration(
              color: theme.colorScheme.background.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(Radii.card),
            ),
            child: Text(text, style: theme.textTheme.small),
          ),
        );
      },
    );
  }
}
