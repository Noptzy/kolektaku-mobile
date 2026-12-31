import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../data/providers/settings_providers.dart';
import '../../../data/providers/toast_providers.dart';
import '../../../widgets/touch_feel.dart';
import '../settings_edit.dart';

class SubtitleLookReset extends ConsumerWidget {
  const SubtitleLookReset({super.key});

  void _reset(WidgetRef ref) {
    final before = ref.read(currentSettingsProvider);
    final settings = ref.read(settingsProvider.notifier);
    settings.change((now) => now.withSubtitleLookOf(defaultSettings));
    ref
        .read(swipeToastProvider.notifier)
        .show(
          message: 'Subtitle kembali ke bawaan.',
          actionLabel: 'Urungkan',
          onAction: () =>
              settings.change((now) => now.withSubtitleLookOf(before)),
        );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scheme = ShadTheme.of(context).colorScheme;
    final changed = !ref
        .watch(currentSettingsProvider)
        .sameSubtitleLook(defaultSettings);
    return IgnorePointer(
      ignoring: !changed,
      child: ExcludeSemantics(
        excluding: !changed,
        child: AnimatedScale(
          scale: changed ? 1 : 0.94,
          duration: Motion.quick,
          curve: Motion.out,
          child: AnimatedOpacity(
            opacity: changed ? 1 : 0,
            duration: Motion.quick,
            child: TouchFeel(
              key: const Key('subtitle-reset'),
              onTap: () => _reset(ref),
              builder: (context, {required pressed, required hovered}) =>
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Container(
                      height: 36,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(
                        color: scheme.pick,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        'Kembalikan',
                        style: words(13, 20, weight: 600, color: scheme.onPick),
                      ),
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
