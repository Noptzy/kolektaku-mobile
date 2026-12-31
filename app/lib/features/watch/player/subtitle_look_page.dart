import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subtitle_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/settings_providers.dart';
import '../../settings/subtitle_look_section.dart';

const _maxHeightFraction = 0.6;

const subtitleSample = 'Ini contoh teks subtitle.';

class SubtitleLookPage extends ConsumerWidget {
  const SubtitleLookPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * _maxHeightFraction,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Spacing.sm,
        children: [
          SubtitleText(
            text: subtitleSample,
            settings: ref.watch(currentSettingsProvider),
            textKey: const Key('subtitle-look-preview'),
          ),
          const Flexible(
            child: SingleChildScrollView(child: SubtitleLookSection()),
          ),
        ],
      ),
    );
  }
}
