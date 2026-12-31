import 'package:flutter/widgets.dart';

import '../../core/theme/app_icons.dart';
import 'auto_next.dart';
import 'player/glass_pill.dart';
import 'player/player_button.dart';
import 'player/player_room.dart';

const _aboveLow = 50.0;

class AutoNextBanner extends StatelessWidget {
  const AutoNextBanner({
    super.key,
    required this.autoNext,
    required this.label,
    required this.room,
  });

  final AutoNext autoNext;
  final String label;
  final PlayerRoom room;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: autoNext,
    builder: (context, child) {
      if (!autoNext.active) return const SizedBox.shrink();
      return Align(
        alignment: Alignment.bottomRight,
        child: Padding(
          padding: room.low + const EdgeInsets.only(bottom: _aboveLow),
          child: BackdropGroup(
            child: Row(
              key: const Key('auto-next'),
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                PlayerButton(
                  key: const Key('auto-next-cancel'),
                  icon: AppIcons.close,
                  label: 'Batal',
                  glass: true,
                  onTap: autoNext.cancel,
                ),
                Flexible(
                  child: GlassPill(
                    key: const Key('auto-next-now'),
                    icon: AppIcons.next,
                    label: '$label dalam ${autoNext.remaining} dtk',
                    onTap: autoNext.now,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
