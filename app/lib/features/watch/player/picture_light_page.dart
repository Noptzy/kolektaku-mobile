import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../../settings/settings_edit.dart';
import '../../settings/settings_labels.dart';
import 'menu/menu_item.dart';
import 'playback_engine.dart';

const hdrLabel = 'HDR';

String pictureLightLabel(PictureLightDto light, {required bool deep}) {
  final name = labelOf(pictureLightOptions, light);
  return deep ? '$name · $hdrLabel' : name;
}

class PictureLightPage extends ConsumerWidget {
  const PictureLightPage({
    super.key,
    required this.control,
    required this.onPicked,
  });

  final PictureLightControl control;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      PlayerMenuOptions<PictureLightDto>(
        options: [
          for (final (light, label) in pictureLightOptions) (label, light),
        ],
        selected: ref.watch(currentSettingsProvider).pictureLight,
        onPicked: (light) {
          control.setLight(light);
          unawaited(
            ref
                .read(settingsProvider.notifier)
                .change((now) => now.copyWith(pictureLight: light)),
          );
          onPicked();
        },
      );
}
