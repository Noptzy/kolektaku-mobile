import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/film_detail.dart';
import '../../widgets/option_list.dart';
import '../../widgets/swipe_sheet.dart';

String seasonLabel(FilmSeasonDto season) {
  final name = season.name.trim();
  final plain = 'Musim ${season.number}';
  final generic = RegExp(r'^(season|musim)\s*\d+$', caseSensitive: false);
  return name.isEmpty || generic.hasMatch(name) ? plain : '$plain: $name';
}

class SeasonPicker extends StatelessWidget {
  const SeasonPicker({
    super.key,
    required this.seasons,
    required this.selected,
    required this.onPicked,
  });

  final List<FilmSeasonDto> seasons;
  final FilmSeasonDto selected;
  final ValueChanged<int> onPicked;

  Future<void> _choose(BuildContext context) async {
    final picked = await showSwipeSheet<int>(
      context: context,
      builder: (sheetContext) => ShadSheet(
        title: const Text('Pilih musim'),
        child: OptionList<int>(
          options: [
            for (final season in seasons) (seasonLabel(season), season.number),
          ],
          selected: selected.number,
          onPicked: (number) => Navigator.of(sheetContext).pop(number),
        ),
      ),
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.screenGutter,
        Spacing.xl,
        Spacing.screenGutter,
        0,
      ),
      child: ShadButton.outline(
        key: const Key('pick-season'),
        width: double.infinity,
        onPressed: seasons.length > 1 ? () => _choose(context) : null,
        trailing: seasons.length > 1
            ? const Icon(LucideIcons.chevronDown, size: 16)
            : null,
        child: Flexible(
          child: Text(
            seasonLabel(selected),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
