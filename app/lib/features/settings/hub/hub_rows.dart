import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/connectivity_providers.dart';
import '../../../widgets/cat_loader.dart' show catFaceAsset;
import '../../../widgets/touch_feel.dart';
import '../../update/update_controller.dart';
import '../../update/update_labels.dart';
import '../../update/update_state.dart';
import '../parts/setting_group.dart';
import '../parts/setting_switch.dart';
import '../settings_logic.dart';
import '../sheets/release_sheet.dart';

const _pressedScale = 0.985;

class HubRow extends StatelessWidget {
  const HubRow({
    super.key,
    required this.title,
    required this.note,
    required this.onTap,
    this.lead,
    this.trail = true,
    this.bare = false,
    this.plate = true,
  });

  final String title;
  final String note;
  final VoidCallback onTap;
  final Widget? lead;
  final bool trail;
  final bool bare;
  final bool plate;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) => AnimatedScale(
        scale: pressed ? _pressedScale : 1,
        duration: Motion.quick,
        curve: Motion.out,
        child: AnimatedContainer(
          duration: Motion.quick,
          constraints: const BoxConstraints(minHeight: 64),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: hovered || pressed
                ? scheme.secondary
                : plate
                ? scheme.card
                : scheme.card.withValues(alpha: 0),
            borderRadius: BorderRadius.circular(bare ? 24 : Radii.joint),
          ),
          child: Row(
            spacing: bare ? Spacing.md : Spacing.lg,
            children: [
              ?lead,
              Expanded(child: _words(scheme)),
              if (trail)
                Icon(AppIcons.right, size: 20, color: scheme.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }

  Widget _words(ShadColorScheme scheme) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(
        title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: words(
          16,
          24,
          weight: 500,
          spacing: 0.15,
          color: scheme.foreground,
        ),
      ),
      if (note.isNotEmpty)
        Text(
          note,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: words(14, 20, color: scheme.mutedForeground),
        ),
    ],
  );
}

class OfflineGroup extends ConsumerWidget {
  const OfflineGroup({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingGroup(
    children: [
      SettingToggle(
        key: const Key('offline-mode'),
        id: null,
        title: 'Mode offline',
        value: ref.watch(offlineModeProvider),
        onChanged: (on) => ref.read(offlineModeProvider.notifier).set(on),
      ),
    ],
  );
}

class ReleaseRow extends ConsumerWidget {
  const ReleaseRow({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final version = ref.watch(appVersionProvider).value;
    final update = ref.watch(updateControllerProvider);
    return HubRow(
      key: const Key('release-row'),
      title: version == null ? 'Kolektaku' : 'Kolektaku $version',
      note: update.phase == UpdatePhase.idle || update.offer == null
          ? 'Catatan rilis'
          : updateStatus(update),
      bare: true,
      plate: false,
      lead: Image.asset(catFaceAsset, width: 44, height: 44),
      onTap: () => showReleaseSheet(context),
    );
  }
}
