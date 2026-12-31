import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../core/theme/kolektaku_tokens.dart';
import '../../core/theme/screen_room.dart';
import '../../data/providers/connectivity_providers.dart';

const offlineBannerText = 'Mode offline · hanya unduhan yang bisa diputar';

class OfflineBanner extends ConsumerWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ShadTheme.of(context);
    final manual = ref.watch(offlineModeProvider);
    return Container(
      key: const Key('offline-banner'),
      margin: ScreenRoom.of(context).sides,
      padding: const EdgeInsets.fromLTRB(
        Spacing.md,
        Spacing.xs,
        Spacing.xs,
        Spacing.xs,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondary,
        borderRadius: BorderRadius.circular(Radii.card),
      ),
      child: Row(
        children: [
          Icon(
            LucideIcons.wifiOff,
            size: 16,
            color: theme.colorScheme.mutedForeground,
          ),
          const SizedBox(width: Spacing.sm),
          Expanded(
            child: Text(offlineBannerText, style: theme.textTheme.small),
          ),
          ShadButton.ghost(
            key: const Key('offline-banner-action'),
            size: ShadButtonSize.sm,
            onPressed: manual
                ? () => ref.read(offlineModeProvider.notifier).set(false)
                : () => ref.read(networkTroubleProvider.notifier).clear(),
            child: Text(manual ? 'Matikan' : 'Coba lagi'),
          ),
        ],
      ),
    );
  }
}
