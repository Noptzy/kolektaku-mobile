import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/screen_room.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../../reader/reader_look.dart';
import '../parts/pref_rows.dart';
import '../parts/setting_choice.dart';
import '../setting_id.dart';
import '../settings_edit.dart';
import '../settings_labels.dart';

class ComicViewRow extends ConsumerWidget {
  const ComicViewRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wide = ScreenRoom.of(context).wide;
    return SettingChoice(
      id: SettingId.comicView,
      options: [
        for (final option in comicViewOptions)
          if (wide || option.$1 != ComicViewDto.double) option,
      ],
      value: comicViewIn(ref.watch(currentSettingsProvider), wide: wide),
      onChanged: (value) => ref
          .read(settingsProvider.notifier)
          .change((now) => now.copyWith(comicView: value)),
    );
  }
}

Widget comicDirectionRow() => PrefChoice(
  id: SettingId.comicDirection,
  options: comicDirectionOptions,
  read: (now) => now.comicDirection,
  write: (now, value) => now.copyWith(comicDirection: value),
  asleep: (now) => now.comicView == ComicViewDto.scroll,
);
