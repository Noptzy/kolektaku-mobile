import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/settings.dart';
import 'settings_edit.dart';
import 'settings_labels.dart';
import 'settings_widgets.dart';
import 'subtitle_look_section.dart';

class SubtitleSection extends ConsumerWidget {
  const SubtitleSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceRow<SubtitleLanguageDto>(
          title: 'Bahasa',
          hint:
              'Kalau bahasa pilihanmu tidak ada di video, dipakai bahasa '
              'lain yang tersedia.',
          options: languageOptions,
          value: ref.watch(currentSettingsProvider).subtitleLanguage,
          onChanged: (value) => ref
              .read(settingsProvider.notifier)
              .change((s) => s.copyWith(subtitleLanguage: value)),
        ),
        const SubtitleLookSection(),
      ],
    );
  }
}
