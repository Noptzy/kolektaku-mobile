import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers/connectivity_providers.dart';
import 'settings_widgets.dart';

class OfflineModeSwitch extends ConsumerWidget {
  const OfflineModeSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SwitchRow(
      key: const Key('offline-mode'),
      title: 'Mode offline',
      hint:
          'Hemat kuota: Kolektaku tidak memakai internet sama sekali, '
          'termasuk di latar. Hanya unduhan yang bisa diputar.',
      value: ref.watch(offlineModeProvider),
      onChanged: (value) => ref.read(offlineModeProvider.notifier).set(value),
    );
  }
}
