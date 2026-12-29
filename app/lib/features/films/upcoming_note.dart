import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_facts.dart';
import 'film_info.dart';

class UpcomingNote extends StatelessWidget {
  const UpcomingNote({super.key, required this.episode});

  final UpcomingEpisodeDto episode;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.md,
        Spacing.screenGutter,
        0,
      ),
      child: Row(
        spacing: Spacing.sm,
        children: [
          Icon(
            LucideIcons.calendarClock,
            size: 16,
            color: theme.colorScheme.primary,
          ),
          Expanded(
            child: Text(
              'Berikutnya: ${upcomingLabel(episode)}',
              style: theme.textTheme.small,
            ),
          ),
        ],
      ),
    );
  }
}
