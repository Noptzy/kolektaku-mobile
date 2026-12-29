import 'package:flutter/services.dart'
    show FilteringTextInputFormatter, TextInputType;
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/media.dart';
import '../../widgets/option_chip.dart';
import '../../widgets/slide_strip.dart';
import '../../widgets/squash_group.dart';

class EpisodeWindows extends StatelessWidget {
  const EpisodeWindows({
    super.key,
    required this.labels,
    required this.selected,
    required this.kind,
    required this.jump,
    required this.missing,
    required this.onPick,
    required this.onJump,
  });

  final List<String> labels;
  final int selected;
  final MediaKindDto kind;
  final TextEditingController jump;
  final bool missing;
  final ValueChanged<int> onPick;
  final VoidCallback onJump;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final unit = kind == MediaKindDto.anime ? 'episode' : 'chapter';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: Spacing.md,
      children: [
        SlideStrip(
          key: const Key('episode-windows'),
          count: labels.length,
          selected: selected,
          look: SquashLook(
            color: theme.colorScheme.primary,
            rest: theme.colorScheme.card,
            restRing: theme.colorScheme.border,
          ),
          itemBuilder: (index) => OptionChip(
            label: labels[index],
            selected: index == selected,
            bare: true,
            onTap: () => onPick(index),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Spacing.screenGutter),
          child: Row(
            spacing: Spacing.sm,
            children: [
              Expanded(
                child: ShadInput(
                  controller: jump,
                  placeholder: Text('Lompat ke $unit'),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  onSubmitted: (_) => onJump(),
                ),
              ),
              ShadButton.outline(
                onPressed: onJump,
                child: const Text('Lompat'),
              ),
            ],
          ),
        ),
        if (missing)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.screenGutter,
            ),
            child: Text(
              'Nomor itu tidak ada di daftar.',
              style: theme.textTheme.small.copyWith(
                color: theme.colorScheme.destructive,
              ),
            ),
          ),
      ],
    );
  }
}
