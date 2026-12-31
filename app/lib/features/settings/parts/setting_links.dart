import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/touch_feel.dart';
import '../setting_id.dart';
import 'setting_frame.dart';

class SettingLink extends StatelessWidget {
  const SettingLink({
    super.key,
    required this.id,
    required this.onTap,
    this.value,
    this.hint,
    this.asleep = false,
  });

  final SettingId id;
  final VoidCallback onTap;
  final String? value;
  final String? hint;
  final bool asleep;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final shown = value;
    return SettingFrame(
      key: Key('setting-${id.name}'),
      id: id,
      title: id.title,
      hint: hint,
      asleep: asleep,
      onTap: onTap,
      label: shown == null ? id.title : '${id.title}, $shown',
      control: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        spacing: Spacing.xs,
        children: [
          if (shown != null)
            Flexible(
              child: Text(
                shown,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: words(
                  14,
                  20,
                  weight: 500,
                  color: scheme.mutedForeground,
                ),
              ),
            ),
          Icon(AppIcons.right, size: 20, color: scheme.mutedForeground),
        ],
      ),
    );
  }
}

class SettingAction extends StatelessWidget {
  const SettingAction({
    super.key,
    required this.id,
    required this.label,
    required this.onTap,
    this.hint,
    this.asleep = false,
  });

  final SettingId id;
  final String label;
  final VoidCallback? onTap;
  final String? hint;
  final bool asleep;

  @override
  Widget build(BuildContext context) => SettingFrame(
    key: Key('setting-${id.name}'),
    id: id,
    title: id.title,
    hint: hint,
    asleep: asleep,
    control: SmallButton(
      key: Key('run-${id.name}'),
      label: label,
      onTap: asleep ? null : onTap,
    ),
  );
}

class SmallButton extends StatelessWidget {
  const SmallButton({
    super.key,
    required this.label,
    required this.onTap,
    this.strong = false,
  });

  final String label;
  final VoidCallback? onTap;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return TouchFeel(
      onTap: onTap,
      builder: (context, {required pressed, required hovered}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: AnimatedScale(
          scale: pressed ? 0.95 : 1,
          duration: Motion.quick,
          curve: Motion.out,
          child: AnimatedContainer(
            duration: Motion.quick,
            constraints: const BoxConstraints(minHeight: 40),
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: ShapeDecoration(
              color: strong
                  ? scheme.primary
                  : hovered
                  ? Color.lerp(scheme.highest, scheme.foreground, 0.08)
                  : scheme.highest,
              shape: const StadiumBorder(),
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: Text(
                label,
                maxLines: 1,
                style: words(
                  14,
                  20,
                  weight: 600,
                  color: strong ? scheme.primaryForeground : scheme.foreground,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
