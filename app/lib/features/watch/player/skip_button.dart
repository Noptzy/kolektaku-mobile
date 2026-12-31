import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';
import '../../../src/rust/dto/stream_extras.dart';
import 'glass_pill.dart';
import 'player_room.dart';
import 'player_session.dart';
import 'skip_logic.dart';

class SkipButton extends StatelessWidget {
  const SkipButton({
    super.key,
    required this.session,
    required this.room,
    required this.lifted,
  });

  final PlayerSession session;
  final PlayerRoom room;
  final bool lifted;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<SkipDto?>(
    valueListenable: session.extras.current,
    builder: (context, range, child) {
      if (range == null) return const SizedBox.shrink();
      return AnimatedPadding(
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
        padding: room.low + EdgeInsets.only(bottom: lifted ? room.aboveLow : 6),
        child: Align(
          alignment: Alignment.bottomRight,
          child: GlassPill(
            key: const Key('skip-button'),
            icon: AppIcons.next,
            label: skipLabel(range),
            onTap: session.extras.skipCurrent,
          ),
        ),
      );
    },
  );
}
