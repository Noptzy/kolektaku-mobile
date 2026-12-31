import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/subtitle_style.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../core/translation_labels.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/translation_providers.dart';
import '../../../src/rust/dto/settings.dart';
import '../../watch/episode_cache.dart';
import '../parts/even_column.dart';
import '../parts/pref_rows.dart';
import '../parts/setting_group.dart';
import '../parts/setting_links.dart';
import '../parts/setting_reveal.dart';
import '../setting_id.dart';
import '../settings_edit.dart';
import '../settings_labels.dart';
import '../sheets/pick_sheet.dart';
import 'download_rows.dart';
import 'settings_body.dart';

bool _muted(SettingsDto now) => now.subtitleLanguage == SubtitleLanguageDto.off;

SettingsBody watchingBody() {
  final main = SettingGroup(
    children: [
      PrefChoice(
        id: SettingId.voice,
        options: voiceOptions,
        read: (now) => now.voice,
        write: (now, value) => now.copyWith(voice: value),
        onSaved: EpisodeCache.shared.clear,
      ),
      PrefChoice(
        id: SettingId.subtitle,
        options: languageOptions,
        read: (now) => now.subtitleLanguage,
        write: (now, value) => now.copyWith(subtitleLanguage: value),
      ),
      const _TranslationRow(),
      PrefChoice(
        id: SettingId.quality,
        options: qualityOptions,
        read: (now) => now.quality,
        write: (now, value) => now.copyWith(quality: value),
      ),
      PrefChoice(
        id: SettingId.pictureLight,
        options: pictureLightOptions,
        read: (now) => now.pictureLight,
        write: (now, value) => now.copyWith(pictureLight: value),
      ),
      PrefToggle(
        id: SettingId.autoNext,
        read: (now) => now.autoNext,
        write: (now, value) => now.copyWith(autoNext: value),
      ),
      PrefToggle(
        id: SettingId.autoSkip,
        read: (now) => now.autoSkip,
        write: (now, value) => now.copyWith(autoSkip: value),
      ),
    ],
  );
  final look = SettingGroup(
    children: [
      PrefChoice(
        id: SettingId.subtitleSize,
        options: sizeOptions,
        read: (now) => now.subtitleSize,
        write: (now, value) => now.copyWith(subtitleSize: value),
        asleep: _muted,
      ),
      PrefChoice(
        id: SettingId.subtitleEdge,
        options: edgeOptions,
        read: (now) => now.subtitleEdge,
        write: (now, value) => now.copyWith(subtitleEdge: value),
        asleep: _muted,
      ),
      PrefSwatches(
        id: SettingId.subtitleInk,
        options: [
          for (final (own, label) in inkOptions) (own, subtitleInk(own), label),
        ],
        read: (now) => now.subtitleColor,
        write: (now, value) => now.copyWith(subtitleColor: value),
        asleep: _muted,
      ),
      PrefChoice(
        id: SettingId.subtitleBox,
        options: opacityOptions,
        read: (now) => now.subtitleBoxOpacity,
        write: (now, value) => now.copyWith(subtitleBoxOpacity: value),
        asleep: _muted,
      ),
      const _BoxInkRow(),
    ],
  );
  const saves = SettingGroup(
    name: 'Unduhan',
    children: [SaveQualityRow(), SaveSubtitleRow()],
  );
  return SettingsBody(
    groups: [main, look, saves],
    pairs: [
      (main, EvenColumn(spacing: Spacing.lg, children: [look, saves])),
    ],
  );
}

class _BoxInkRow extends ConsumerWidget {
  const _BoxInkRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingReveal(
    shown:
        ref.watch(currentSettingsProvider).subtitleBoxOpacity !=
        SubtitleBoxOpacityDto.off,
    child: PrefSwatches(
      id: SettingId.subtitleBoxInk,
      options: [
        for (final (own, label) in boxInkOptions)
          (own, subtitleBoxInk(own), label),
      ],
      read: (now) => now.subtitleBoxColor,
      write: (now, value) => now.copyWith(subtitleBoxColor: value),
      asleep: _muted,
    ),
  );
}

class _TranslationRow extends ConsumerWidget {
  const _TranslationRow();

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    TranslationLanguageDto now,
  ) async {
    final picked = await pickFromSheet<TranslationLanguageDto>(
      context,
      title: SettingId.translation.title,
      options: [
        for (final one in TranslationLanguageDto.values)
          (one, translationLanguageNames[one]!),
      ],
      value: now,
    );
    if (picked == null) return;
    await ref
        .read(settingsProvider.notifier)
        .change((now) => now.copyWith(translation: picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentSettingsProvider).translation;
    final paused = ref.watch(translationPauseProvider).value;
    return SettingLink(
      id: SettingId.translation,
      value: translationLanguageNames[now],
      hint: paused == null || now == TranslationLanguageDto.off
          ? null
          : 'Dicoba lagi pukul ${clockLabelOfSecs(paused)}',
      onTap: () => _pick(context, ref, now),
    );
  }
}
