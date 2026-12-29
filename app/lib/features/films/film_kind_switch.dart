import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/films.dart';
import '../../widgets/pressable.dart';

String filmKindLabel(FilmKindDto kind) => switch (kind) {
  FilmKindDto.movie => 'Film',
  FilmKindDto.series => 'Series',
};

class FilmKindSwitch extends StatelessWidget {
  const FilmKindSwitch({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final FilmKindDto value;
  final ValueChanged<FilmKindDto> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: BorderRadius.circular(Radii.poster),
        border: Border.all(color: scheme.border),
      ),
      child: Row(
        children: [
          for (final kind in FilmKindDto.values)
            Expanded(
              child: _Segment(
                key: Key('film-kind-${kind.name}'),
                label: filmKindLabel(kind),
                selected: kind == value,
                onTap: () => onChanged(kind),
              ),
            ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    final scheme = theme.colorScheme;
    return Pressable(
      onTap: onTap,
      selected: selected,
      label: label,
      minSize: Sizes.touchTarget,
      child: AnimatedContainer(
        duration: Motion.quick,
        margin: const EdgeInsets.all(3),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? scheme.accent : const Color(0x00000000),
          borderRadius: BorderRadius.circular(Radii.poster - 3),
        ),
        child: Text(
          label,
          style: theme.textTheme.small.copyWith(
            color: selected ? scheme.foreground : scheme.mutedForeground,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
