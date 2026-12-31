import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../parts/setting_group.dart';
import '../setting_id.dart';
import '../setting_search.dart';
import 'hub_rows.dart';
import 'support_row.dart';

class SettingResults extends StatelessWidget {
  const SettingResults({
    super.key,
    required this.typed,
    required this.onPick,
    this.full = true,
  });

  final String typed;
  final ValueChanged<SettingId> onPick;
  final bool full;

  @override
  Widget build(BuildContext context) {
    final found = findSettings(typed);
    final offline = full && wordsMatch(typed, offlineWords);
    final releases = full && wordsMatch(typed, releaseWords);
    final support = full && wordsMatch(typed, supportWords);
    if (found.isEmpty && !offline && !support && !releases) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
        child: Text(
          'Tidak ada setelan “$typed”.',
          textAlign: TextAlign.center,
          style: words(
            14,
            20,
            color: ShadTheme.of(context).colorScheme.mutedForeground,
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        if (found.isNotEmpty)
          SettingGroup(
            children: [
              for (final id in found)
                HubRow(
                  key: Key('found-${id.name}'),
                  title: id.title,
                  note: settingTrail(id),
                  trail: false,
                  plate: full,
                  onTap: () => onPick(id),
                ),
            ],
          ),
        if (offline) const OfflineGroup(),
        if (support) const SupportRow(),
        if (releases) const ReleaseRow(),
      ],
    );
  }
}
