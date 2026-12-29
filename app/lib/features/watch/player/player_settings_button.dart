import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../widgets/swipe_sheet.dart';
import 'player_session.dart';
import 'player_settings.dart';
import 'player_settings_sheet.dart';

class PlayerSettingsButton extends StatelessWidget {
  const PlayerSettingsButton({
    super.key,
    required this.session,
    required this.onInteract,
    this.audioPage,
    this.audioLabel,
  });

  final PlayerSession session;
  final VoidCallback onInteract;
  final SettingPage? audioPage;
  final String? audioLabel;

  @override
  Widget build(BuildContext context) {
    return ShadIconButton.ghost(
      key: const Key('player-settings'),
      icon: const Icon(LucideIcons.settings),
      onPressed: () {
        onInteract();
        final changes = settingChanges(session);
        showSwipeSheet<void>(
          context: context,
          builder: (sheet) => Consumer(
            builder: (_, ref, _) {
              final look = ref.watch(currentSettingsProvider);
              return PlayerSettingsSheet(
                changes: changes,
                choices: () => settingChoices(
                  session: session,
                  onInteract: onInteract,
                  audioPage: audioPage,
                  audioLabel: audioLabel,
                  look: look,
                ),
                close: () => Navigator.of(sheet).pop(),
              );
            },
          ),
        );
      },
    );
  }
}
