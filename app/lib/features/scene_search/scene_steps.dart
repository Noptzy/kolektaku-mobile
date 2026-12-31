import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_text.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../widgets/shelf.dart';

const sceneSteps = [
  'Pilih gambar dari anime',
  'Kami cari judul, episode, dan menitnya',
  'Pilih hasilnya, lalu langsung menonton',
];

const _badgeSize = 28.0;

class SceneSteps extends StatelessWidget {
  const SceneSteps({super.key});

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final steps = [
      for (final (index, text) in sceneSteps.indexed)
        _Step(number: index + 1, text: text),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.sm,
      children: [
        const ShelfHead(title: 'Cara kerjanya'),
        if (wide)
          Row(
            spacing: Spacing.md,
            children: [for (final step in steps) Expanded(child: step)],
          )
        else
          ...steps,
      ],
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Row(
      spacing: Spacing.md,
      children: [
        Container(
          width: _badgeSize,
          height: _badgeSize,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: scheme.primary,
            shape: BoxShape.circle,
          ),
          child: Text(
            '$number',
            style: theme.textTheme.badge.copyWith(
              color: scheme.primaryForeground,
            ),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.body.copyWith(color: scheme.foreground),
          ),
        ),
      ],
    );
  }
}
