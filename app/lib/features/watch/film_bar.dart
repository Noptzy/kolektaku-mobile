import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'player/player_settings_button.dart';
import 'watch_controller.dart';
import 'watch_labels.dart';

class FilmBar extends StatelessWidget {
  const FilmBar({super.key, required this.controller, required this.onBack});

  final WatchController controller;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final session = controller.session;
    return Row(
      children: [
        ShadIconButton.ghost(
          key: const Key('back'),
          icon: const Icon(LucideIcons.arrowLeft),
          onPressed: onBack,
        ),
        Expanded(
          child: Text(
            watchTitle(controller.request, controller.current),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ShadTheme.of(context).textTheme.small,
          ),
        ),
        if (session != null)
          PlayerSettingsButton(session: session, onInteract: () {}),
      ],
    );
  }
}
