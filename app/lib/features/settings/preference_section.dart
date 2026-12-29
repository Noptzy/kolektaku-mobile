import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/settings_providers.dart';
import '../../src/rust/dto/settings.dart';
import 'settings_edit.dart';
import 'settings_labels.dart';
import 'settings_widgets.dart';

class PreferenceSection extends ConsumerWidget {
  const PreferenceSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(currentSettingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ChoiceRow<HomeFocusDto>(
          title: 'Utama di Beranda',
          hint:
              'Jenis ini mengisi bagian atas Beranda: slide besar, Top 10, '
              'dan yang baru.',
          options: homeFocusOptions,
          value: settings.homeFocus,
          onChanged: (value) => ref
              .read(settingsProvider.notifier)
              .change((current) => current.copyWith(homeFocus: value)),
        ),
      ],
    );
  }
}
