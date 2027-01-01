import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/connectivity_providers.dart';
import '../../update/update_controller.dart';
import '../../update/update_labels.dart';
import '../../update/update_providers.dart';
import '../../update/update_state.dart';
import '../parts/setting_links.dart';
import '../release_notes.dart';
import 'release_tile.dart';
import 'settings_sheet.dart';

Future<void> showReleaseSheet(BuildContext context) => showSettingsSheet<void>(
  context: context,
  title: 'Catatan rilis',
  roomy: true,
  action: const _UpdateButton(),
  builder: (sheet) => const _Releases(),
);

class _UpdateButton extends ConsumerWidget {
  const _UpdateButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(updateControllerProvider);
    final offline = ref.watch(offlineModeProvider);
    final controller = ref.read(updateControllerProvider.notifier);
    final offered = state.offer != null;
    final (label, run) = switch (state.phase) {
      UpdatePhase.checking => ('Mengecek…', null),
      UpdatePhase.downloading => ('Mengunduh…', null),
      UpdatePhase.installing => ('Memasang…', null),
      UpdatePhase.available when !ref.watch(updatesInPlaceProvider) => (
        'Buka unduhan',
        controller.openReleasePage,
      ),
      UpdatePhase.available => ('Unduh', controller.download),
      UpdatePhase.ready => ('Pasang', controller.install),
      UpdatePhase.failed when offered => (
        'Coba lagi',
        state.path == null ? controller.download : controller.install,
      ),
      _ => ('Cek versi baru', controller.checkNow),
    };
    return SmallButton(
      key: const Key('release-update'),
      label: label,
      strong: offered && run != null,
      onTap: offline ? null : run,
    );
  }
}

class _Releases extends ConsumerStatefulWidget {
  const _Releases();

  @override
  ConsumerState<_Releases> createState() => _ReleasesState();
}

class _ReleasesState extends ConsumerState<_Releases> {
  String? _open;

  @override
  Widget build(BuildContext context) {
    final notes = ref.watch(releaseNotesProvider).value ?? const [];
    final update = ref.watch(updateControllerProvider);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.md,
        children: [
          if (update.phase != UpdatePhase.idle) _Status(state: update),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Column(
              spacing: 2,
              children: [
                for (final note in notes)
                  ReleaseTile(
                    note: note,
                    open: _open == note.version,
                    onTap: () => setState(
                      () => _open = _open == note.version ? null : note.version,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({required this.state});

  final UpdateState state;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final notes = state.offer?.notes.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: Spacing.sm,
        children: [
          Text(
            updateStatus(state),
            key: const Key('release-status'),
            style: words(14, 20, weight: 500, color: scheme.primary),
          ),
          if (state.phase == UpdatePhase.downloading)
            ShadProgress(value: state.fraction, minHeight: 6),
          if (notes.isNotEmpty)
            Text(
              notes,
              key: const Key('offer-notes'),
              style: words(14, 20, color: scheme.mutedForeground),
            ),
        ],
      ),
    );
  }
}
