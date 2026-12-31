import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/providers/connectivity_providers.dart';
import '../../../data/providers/gateway_providers.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/source_providers.dart';
import '../../../src/rust/dto/catalog_keys.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/torrent.dart';
import '../catalog_key_labels.dart';
import '../catalog_keys_provider.dart';
import '../parts/setting_choice.dart';
import '../parts/setting_links.dart';
import '../parts/setting_reveal.dart';
import '../parts/setting_switch.dart';
import '../setting_id.dart';
import '../settings_labels.dart';
import '../settings_logic.dart';
import '../sheets/key_sheet.dart';
import '../sheets/ask_sheet.dart';
import '../sheets/source_sheet.dart';
import '../torrent_section.dart' show torrentSettingsProvider;

const offlineHint = 'Berhenti selama mode offline.';

String sourceValue(List<SourceEntry> entries, String? chosen) {
  for (final (:status, :number) in entries) {
    if (status.id == chosen) return 'Sumber $number';
  }
  if (entries.isEmpty) return '';
  return '${entries.where((one) => one.status.enabled).length} aktif';
}

class KindSourcesRow extends ConsumerWidget {
  const KindSourcesRow({super.key, required this.id, required this.kind});

  final SettingId id;
  final MediaKindDto kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entries = numberedSources(
      ref.watch(sourceStatusProvider).value ?? const [],
      kind,
    );
    final chosen = kind == MediaKindDto.anime
        ? ref.watch(currentSettingsProvider).animeSource
        : null;
    return SettingLink(
      id: id,
      value: sourceValue(entries, chosen),
      hint: allOff(entries)
          ? kind == MediaKindDto.anime
                ? 'Semua mati, tidak ada yang bisa ditonton.'
                : 'Semua mati, tidak ada yang bisa dibaca.'
          : null,
      onTap: () => showSourceSheet(context, kind),
    );
  }
}

Future<void> _saveTorrent(WidgetRef ref, TorrentSettingsDto wanted) async {
  await ref.read(torrentGatewayProvider).saveSettings(wanted);
  ref.invalidate(torrentSettingsProvider);
}

class TorrentRow extends ConsumerWidget {
  const TorrentRow({super.key});

  Future<void> _switch(BuildContext context, WidgetRef ref, bool on) async {
    final now = await ref.read(torrentSettingsProvider.future);
    if (on) {
      if (!context.mounted) return;
      final agreed = await askFirst(
        context,
        title: 'Nyalakan torrent?',
        message:
            'Memakai 0,5–4 GB per episode, dan alamat IP-mu terlihat oleh '
            'orang yang membagikan berkasnya.',
        agree: 'Nyalakan',
      );
      if (!agreed) return;
    }
    await _saveTorrent(
      ref,
      TorrentSettingsDto(enabled: on, cacheMb: now.cacheMb),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(torrentSettingsProvider).value;
    final offline = ref.watch(offlineModeProvider);
    return SettingToggle(
      id: SettingId.torrent,
      value: now?.enabled ?? false,
      asleep: offline || now == null,
      hint: offline ? offlineHint : null,
      onChanged: (on) => _switch(context, ref, on),
    );
  }
}

class TorrentCacheRow extends ConsumerWidget {
  const TorrentCacheRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(torrentSettingsProvider).value;
    return SettingReveal(
      shown: now?.enabled ?? false,
      child: SettingChoice(
        id: SettingId.torrentCache,
        options: torrentCacheOptions,
        value: now?.cacheMb ?? torrentCacheOptions.first.$1,
        asleep: ref.watch(offlineModeProvider),
        onChanged: (cache) => _saveTorrent(
          ref,
          TorrentSettingsDto(enabled: now?.enabled ?? false, cacheMb: cache),
        ),
      ),
    );
  }
}

class CatalogKeyRow extends ConsumerWidget {
  const CatalogKeyRow({super.key, required this.id, required this.service});

  final SettingId id;
  final CatalogServiceDto service;

  Future<void> _tap(BuildContext context, WidgetRef ref, bool stored) async {
    if (!stored) return showKeySheet(context, service);
    final copy = catalogKeyCopy(service);
    final agreed = await askFirst(
      context,
      title: 'Cabut kunci ${copy.title}?',
      message: 'Yang diambil dari ${copy.title}: ${copy.gives}',
      agree: 'Cabut',
    );
    if (!agreed) return;
    await ref.read(catalogKeyGatewayProvider).remove(service);
    refreshCatalogKeys(ref);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final keys = ref.watch(catalogKeysProvider).value;
    final stored = keys != null && keyIsSet(keys, service);
    return SettingLink(
      id: id,
      value: keys == null ? null : (stored ? 'Terpasang' : 'Belum ada'),
      onTap: () => _tap(context, ref, stored),
    );
  }
}
