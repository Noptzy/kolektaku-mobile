import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/accent_palette.dart';
import '../../../data/providers/connectivity_providers.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/source_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../news_prefs.dart';
import '../settings_labels.dart';
import '../settings_pages.dart';

String watchingSummary(SettingsDto now) {
  final subtitle = now.subtitleLanguage == SubtitleLanguageDto.off
      ? 'Subtitle mati'
      : 'Subtitle ${labelOf(languageOptions, now.subtitleLanguage)}';
  return now.quality == QualityDto.auto
      ? subtitle
      : '$subtitle · ${labelOf(qualityOptions, now.quality)}';
}

String readingSummary(SettingsDto now) {
  final comic = switch (now.comicView) {
    ComicViewDto.scroll => 'digulir',
    _ => '1 halaman',
  };
  final size = labelOf(readingSizeOptions, now.readingSize).toLowerCase();
  return 'Komik $comic · huruf $size';
}

String accentName(String hex) {
  for (final preset in accentPresets) {
    if (accentToHex(preset.color) == hex) return preset.label;
  }
  return 'Warna sendiri';
}

final hubSummaryProvider = Provider.autoDispose.family<String, SettingsPage>((
  ref,
  page,
) {
  final now = ref.watch(currentSettingsProvider);
  switch (page) {
    case SettingsPage.watching:
      return watchingSummary(now);
    case SettingsPage.reading:
      return readingSummary(now);
    case SettingsPage.news:
      return newsSummary(
        ref.watch(newsPrefsProvider).value,
        offline: ref.watch(offlineModeProvider),
      );
    case SettingsPage.app:
      final sources = ref.watch(sourceStatusProvider).value ?? const [];
      final live = sources.where((one) => one.enabled).length;
      return sources.isEmpty
          ? accentName(now.accent)
          : '${accentName(now.accent)} · $live sumber aktif';
  }
});
