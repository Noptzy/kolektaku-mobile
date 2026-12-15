import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../data/providers/gateway_providers.dart';
import '../../src/rust/dto/torrent.dart';
import '../collection/confirm_sheet.dart';
import 'settings_widgets.dart';

const torrentCacheChoices = [(1024, '1 GB'), (2048, '2 GB'), (4096, '4 GB')];

final torrentSettingsProvider = FutureProvider<TorrentSettingsDto>(
  (ref) => ref.watch(torrentGatewayProvider).settings(),
);

String torrentSummary(TorrentSettingsDto? settings) {
  if (settings == null || !settings.enabled) return 'Mati';
  final cache = torrentCacheChoices
      .where((choice) => choice.$1 == settings.cacheMb)
      .map((choice) => choice.$2)
      .firstOrNull;
  return 'Nyala · cache ${cache ?? '${settings.cacheMb} MB'}';
}

class TorrentSection extends ConsumerWidget {
  const TorrentSection({super.key});

  Future<void> _save(WidgetRef ref, TorrentSettingsDto chosen) async {
    await ref.read(torrentGatewayProvider).saveSettings(chosen);
    ref.invalidate(torrentSettingsProvider);
  }

  Future<void> _switch(
    BuildContext context,
    WidgetRef ref,
    TorrentSettingsDto now,
    bool on,
  ) async {
    if (on) {
      final agreed = await confirmSheet(
        context,
        title: 'Nyalakan torrent?',
        message:
            'Torrent memakai banyak data, 0,5–4 GB per episode. Alamat IP-mu '
            'terlihat oleh orang yang membagikan file. HP tidak mengunggah apa '
            'pun, jadi rilis yang sepi bisa tersendat.',
        confirmLabel: 'Nyalakan',
      );
      if (!agreed) return;
    }
    await _save(ref, TorrentSettingsDto(enabled: on, cacheMb: now.cacheMb));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(torrentSettingsProvider).value;
    if (now == null) return const SizedBox(height: 120);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SwitchRow(
          key: const Key('torrent-switch'),
          title: 'Torrent',
          hint: 'Muncul di Ganti server sebagai pilihan tambahan.',
          value: now.enabled,
          onChanged: (on) => _switch(context, ref, now, on),
        ),
        ChoiceRow<int>(
          title: 'Batas cache',
          hint: 'File torrent lama dihapus lebih dulu saat cache penuh.',
          options: torrentCacheChoices,
          value: now.cacheMb,
          onChanged: (cacheMb) => _save(
            ref,
            TorrentSettingsDto(enabled: now.enabled, cacheMb: cacheMb),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(Spacing.screenGutter),
          child: Text(
            'Mati saat mode offline. Rilis yang tidak bisa diputar HP ini '
            'disembunyikan.',
            style: ShadTheme.of(context).textTheme.muted,
          ),
        ),
      ],
    );
  }
}
