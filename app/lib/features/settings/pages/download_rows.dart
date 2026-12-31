import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/download_providers.dart';
import '../../../src/rust/dto/downloads.dart';
import '../parts/setting_choice.dart';
import '../setting_id.dart';
import '../settings_labels.dart';

Future<void> _saveDownloads(WidgetRef ref, DownloadSettingsDto wanted) async {
  await ref.read(downloadGatewayProvider).saveSettings(wanted);
  ref.invalidate(downloadSettingsProvider);
}

const _firstDownloads = DownloadSettingsDto(
  subtitles: DownloadSubtitlesDto.translated,
  quality: '720',
);

class SaveQualityRow extends ConsumerWidget {
  const SaveQualityRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(downloadSettingsProvider).value ?? _firstDownloads;
    return SettingChoice(
      id: SettingId.saveQuality,
      options: saveQualityOptions,
      value: now.quality,
      onChanged: (value) => _saveDownloads(
        ref,
        DownloadSettingsDto(subtitles: now.subtitles, quality: value),
      ),
    );
  }
}

class SaveSubtitleRow extends ConsumerWidget {
  const SaveSubtitleRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(downloadSettingsProvider).value ?? _firstDownloads;
    return SettingChoice(
      id: SettingId.saveSubtitle,
      options: saveSubtitleOptions,
      value: now.subtitles,
      onChanged: (value) => _saveDownloads(
        ref,
        DownloadSettingsDto(subtitles: value, quality: now.quality),
      ),
    );
  }
}
