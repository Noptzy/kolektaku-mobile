import 'package:flutter/widgets.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import 'player_button.dart';

const _shade = [
  Shadow(color: Color(0x80000000), blurRadius: 6, offset: Offset(0, 1)),
];

class PlayerTop extends StatelessWidget {
  const PlayerTop({
    super.key,
    required this.title,
    required this.onBack,
    this.line,
    this.tools,
    this.showsWords = true,
  });

  final String title;
  final String? line;
  final VoidCallback onBack;
  final Widget? tools;
  final bool showsWords;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 8,
    children: [
      PlayerButton(
        key: const Key('back'),
        icon: AppIcons.back,
        label: 'Kembali',
        glass: true,
        onTap: onBack,
      ),
      Expanded(
        child: showsWords
            ? IgnorePointer(child: _words())
            : const SizedBox.shrink(),
      ),
      ?tools,
    ],
  );

  Widget _words() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        title,
        key: const Key('player-title'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: words(
          16,
          24,
          weight: 500,
          spacing: 0.15,
          color: playerWhite,
        ).copyWith(shadows: _shade),
      ),
      if (line case final text? when text.isNotEmpty)
        Text(
          text,
          key: const Key('episode-line'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: words(
            13,
            18,
            color: playerWhite.withValues(alpha: 0.85),
          ).copyWith(shadows: _shade),
        ),
    ],
  );
}
