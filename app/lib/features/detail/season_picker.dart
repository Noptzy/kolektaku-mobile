import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../widgets/slide_strip.dart';
import '../../widgets/squash_group.dart';
import 'season_card.dart';

export 'season_card.dart' show SeasonOption;

class SeasonPicker<T> extends StatelessWidget {
  const SeasonPicker({
    super.key,
    required this.options,
    required this.selected,
    required this.onPicked,
    this.top = Spacing.xl,
  });

  final List<SeasonOption<T>> options;
  final T selected;
  final ValueChanged<T> onPicked;
  final double top;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final chosen = options.indexWhere((option) => option.value == selected);
    return SlideStrip(
      key: const Key('pick-season'),
      top: top,
      count: options.length,
      selected: chosen,
      look: SquashLook(
        color: scheme.primary,
        radius: Radii.card,
        rest: scheme.card,
        restRing: scheme.border,
      ),
      itemBuilder: (index) => SeasonCard<T>(
        option: options[index],
        selected: index == chosen,
        onTap: () => onPicked(options[index].value),
      ),
    );
  }
}
