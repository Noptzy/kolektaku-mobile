import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../platform/device_kind.dart';
import '../../core/theme/kolektaku_tokens.dart';
import '../../src/rust/dto/torrent.dart';
import '../../widgets/pressable.dart';
import '../../widgets/source_logo.dart';
import 'server_choice.dart';
import 'server_group.dart';
import 'torrent_confirm.dart';
import 'torrent_offer.dart';

class TorrentOptions extends StatelessWidget {
  const TorrentOptions({
    super.key,
    required this.offer,
    required this.onChoice,
  });

  final Future<TorrentChoices> offer;
  final ValueChanged<ServerChoice> onChoice;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<TorrentChoices>(
      future: offer,
      builder: (context, snapshot) {
        final found = snapshot.data;
        final note = switch ((snapshot.connectionState, found)) {
          (ConnectionState.done, null) || (_, TorrentChoices(failed: true)) =>
            'Rilis torrent belum bisa dicari.',
          (_, null) => 'Mencari rilis torrent…',
          (_, TorrentChoices(enabled: false)) =>
            'Torrent mati. Nyalakan di Pengaturan › Aplikasi.',
          (_, TorrentChoices(choices: [])) =>
            'Belum ada rilis torrent yang bisa diputar $deviceName ini.',
          _ => null,
        };
        return Column(
          key: const Key('torrent-options'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const GroupHeading(
              title: torrentName,
              note: 'Cadangan, sampai 4K. Tidak dipilih otomatis.',
            ),
            if (note != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
                child: Text(
                  note,
                  key: const Key('torrent-note'),
                  style: ShadTheme.of(context).textTheme.muted,
                ),
              )
            else
              for (final choice in found!.choices)
                TorrentRow(
                  choice: choice,
                  onTap: () async {
                    final needsOk = found.metered;
                    if (needsOk && !await confirmTorrentData(context, choice)) {
                      return;
                    }
                    onChoice(UseTorrent(choice));
                  },
                ),
          ],
        );
      },
    );
  }
}

class TorrentRow extends StatelessWidget {
  const TorrentRow({super.key, required this.choice, required this.onTap});

  final TorrentChoiceDto choice;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ShadTheme.of(context);
    return Pressable(
      key: Key('torrent-option-${choice.infoHash}'),
      onTap: onTap,
      minSize: Sizes.touchTarget,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Spacing.sm),
        child: Row(
          children: [
            SourceLogo(sourceId: choice.index, label: torrentName),
            const SizedBox(width: Spacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    torrentLabel(choice),
                    style: theme.textTheme.p.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    choice.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.muted.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            if (choice.best)
              Text(
                'Terbaik',
                style: theme.textTheme.small.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
