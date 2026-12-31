import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/kind_names.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/connectivity_providers.dart';
import '../../../data/providers/gateway_providers.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/source_providers.dart';
import '../../../src/rust/dto/media.dart';
import '../../../src/rust/dto/sources.dart';
import '../parts/setting_links.dart';
import '../settings_edit.dart';
import '../settings_logic.dart';
import '../source_ping_board.dart';
import '../source_ping_labels.dart';
import 'settings_sheet.dart';
import 'source_row.dart';

Future<void> showSourceSheet(BuildContext context, MediaKindDto kind) =>
    showSettingsSheet<void>(
      context: context,
      title: 'Sumber ${kindNoun(kind)}',
      builder: (sheet) => _SourceSheet(kind: kind),
    );

class _SourceSheet extends ConsumerStatefulWidget {
  const _SourceSheet({required this.kind});

  final MediaKindDto kind;

  @override
  ConsumerState<_SourceSheet> createState() => _SourceSheetState();
}

class _SourceSheetState extends ConsumerState<_SourceSheet> {
  late final SourcePingBoard _board = SourcePingBoard(
    ref.read(sourceGatewayProvider),
  );

  bool get _hasMain => widget.kind == MediaKindDto.anime;

  @override
  void dispose() {
    _board.dispose();
    super.dispose();
  }

  void _setMain(String? id) => ref
      .read(settingsProvider.notifier)
      .change((now) => now.withAnimeSource(id));

  Future<void> _enable(SourceStatusDto source, bool on) async {
    final chosen = ref.read(currentSettingsProvider).animeSource;
    if (!on && _hasMain && chosen == source.id) _setMain(null);
    await ref.read(sourceGatewayProvider).setEnabled(source.id, on);
    ref.invalidate(sourceStatusProvider);
  }

  Future<void> _makeMain(SourceStatusDto source) async {
    _setMain(source.id);
    if (!source.enabled) await _enable(source, true);
  }

  String _note(SourceStatusDto source, bool main) {
    final ping = _board.results[source.id];
    final health = !source.enabled
        ? null
        : _board.checking.contains(source.id)
        ? 'Mengecek…'
        : ping != null
        ? pingReading(ping).text
        : source.skipped
        ? 'Dilewati sebentar karena bermasalah'
        : null;
    final parts = [if (main) 'Dicoba dulu', ?health];
    return parts.isEmpty ? source.summary : parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(sourceStatusProvider).value ?? const [];
    final entries = numberedSources(all, widget.kind);
    final chosen = ref.watch(currentSettingsProvider).animeSource;
    final offline = ref.watch(offlineModeProvider);
    final live = [
      for (final one in entries)
        if (one.status.enabled) one.status.id,
    ];
    return ListenableBuilder(
      listenable: _board,
      builder: (context, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.lg,
        children: [
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                spacing: 2,
                children: [
                  if (_hasMain)
                    SourceRow(
                      title: 'Otomatis',
                      main: chosen == null,
                      onMain: () => _setMain(null),
                    ),
                  for (final (:status, :number) in entries)
                    SourceRow(
                      title: 'Sumber $number',
                      sourceId: status.id,
                      note: _note(status, _hasMain && chosen == status.id),
                      main: _hasMain && chosen == status.id,
                      enabled: status.enabled,
                      onMain: _hasMain ? () => _makeMain(status) : null,
                      onEnabled: (on) => _enable(status, on),
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: SmallButton(
                key: const Key('ping-all'),
                label: _board.busy ? 'Mengecek…' : 'Cek koneksi',
                onTap: _board.busy || offline || live.isEmpty
                    ? null
                    : () => _board.check(live),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
