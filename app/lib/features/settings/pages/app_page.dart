import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/routes.dart';
import '../../../core/theme/accent_palette.dart';
import '../../../core/theme/accent_preview_provider.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../src/rust/dto/catalog_keys.dart';
import '../../../src/rust/dto/media.dart';
import '../history_eraser.dart';
import '../parts/hue_bar.dart';
import '../parts/pref_rows.dart';
import '../parts/setting_frame.dart';
import '../parts/setting_group.dart';
import '../parts/setting_links.dart';
import '../parts/setting_swatches.dart';
import '../setting_id.dart';
import '../settings_edit.dart';
import '../settings_labels.dart';
import 'settings_body.dart';
import 'source_rows.dart';

SettingsBody appBody() {
  final look = SettingGroup(
    children: [
      const _AccentRow(),
      PrefToggle(
        id: SettingId.glass,
        hint: 'Matikan kalau terasa berat.',
        read: (now) => now.glassEffect,
        write: (now, value) => now.copyWith(glassEffect: value),
      ),
    ],
  );
  final content = SettingGroup(
    children: [
      PrefChoice(
        id: SettingId.homeFocus,
        options: homeFocusOptions,
        read: (now) => now.homeFocus,
        write: (now, value) => now.copyWith(homeFocus: value),
      ),
      const _RouteRow(id: SettingId.downloads, path: Routes.downloads),
      const _HistoryRow(),
      const _RouteRow(id: SettingId.welcome, path: Routes.welcome),
    ],
  );
  const sources = [
    KindSourcesRow(id: SettingId.animeSources, kind: MediaKindDto.anime),
    KindSourcesRow(id: SettingId.comicSources, kind: MediaKindDto.manga),
    KindSourcesRow(id: SettingId.novelSources, kind: MediaKindDto.novel),
  ];
  const extras = [
    TorrentRow(),
    TorrentCacheRow(),
    CatalogKeyRow(id: SettingId.tmdbKey, service: CatalogServiceDto.tmdb),
    CatalogKeyRow(id: SettingId.malKey, service: CatalogServiceDto.mal),
  ];
  return SettingsBody(
    groups: [
      look,
      content,
      const SettingGroup(name: 'Sumber', children: [...sources, ...extras]),
    ],
    pairs: [
      (look, content),
      (
        const SettingGroup(name: 'Sumber', children: sources),
        const SettingGroup(lowered: true, children: extras),
      ),
    ],
  );
}

class _AccentRow extends ConsumerWidget {
  const _AccentRow();

  void _save(WidgetRef ref, String hex) {
    ref
        .read(settingsProvider.notifier)
        .change((now) => now.copyWith(accent: hex));
    ref.read(accentPreviewProvider.notifier).set(null);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(currentSettingsProvider).accent;
    final hue = HSLColor.fromColor(accentColorFromSettings(now)).hue;
    return SettingFrame(
      key: Key('setting-${SettingId.accent.name}'),
      id: SettingId.accent,
      title: SettingId.accent.title,
      below: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.sm,
        children: [
          SettingSwatches<String>(
            options: [
              for (final preset in accentPresets)
                (accentToHex(preset.color), preset.color, preset.label),
            ],
            value: now,
            onChanged: (hex) => _save(ref, hex),
          ),
          HueBar(
            hue: hue,
            onChanged: (value) => ref
                .read(accentPreviewProvider.notifier)
                .set(accentColorFromHue(value)),
            onDone: (value) =>
                _save(ref, accentToHex(accentColorFromHue(value))),
          ),
        ],
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({required this.id, required this.path});

  final SettingId id;
  final String path;

  @override
  Widget build(BuildContext context) =>
      SettingLink(id: id, onTap: () => context.push(path));
}

class _HistoryRow extends ConsumerWidget {
  const _HistoryRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leaving = ref.watch(historyEraserProvider);
    return SettingAction(
      id: SettingId.history,
      label: 'Hapus',
      asleep: leaving,
      onTap: () => ref.read(historyEraserProvider.notifier).start(),
    );
  }
}
