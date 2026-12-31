import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/source_logo.dart';
import '../../../widgets/touch_feel.dart';
import '../parts/setting_switch.dart';
import 'pick_sheet.dart';

class SourceRow extends StatelessWidget {
  const SourceRow({
    super.key,
    required this.title,
    this.sourceId,
    this.note = '',
    this.main = false,
    this.enabled,
    this.onMain,
    this.onEnabled,
  });

  final String title;
  final String? sourceId;
  final String note;
  final bool main;
  final bool? enabled;
  final VoidCallback? onMain;
  final ValueChanged<bool>? onEnabled;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final on = enabled;
    final logo = sourceId;
    return AnimatedContainer(
      duration: Motion.quick,
      decoration: BoxDecoration(
        color: main ? scheme.pick : scheme.pick.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              selected: onMain == null ? null : main,
              child: TouchFeel(
                key: Key('main-${sourceId ?? 'auto'}'),
                onTap: onMain,
                builder: (context, {required pressed, required hovered}) =>
                    Container(
                      constraints: const BoxConstraints(minHeight: 60),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: Spacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: onMain != null && !main && (hovered || pressed)
                            ? sheetWash
                            : null,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        spacing: Spacing.md,
                        children: [
                          if (logo != null)
                            SourceLogo(sourceId: logo, label: title),
                          Expanded(child: _words(scheme)),
                        ],
                      ),
                    ),
              ),
            ),
          ),
          if (on != null)
            Semantics(
              toggled: on,
              child: TouchFeel(
                key: Key('switch-$sourceId'),
                label: title,
                onTap: () => onEnabled?.call(!on),
                builder: (context, {required pressed, required hovered}) =>
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: SwitchFace(on: on, onPick: main),
                    ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _words(ShadColorScheme scheme) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        title,
        style: words(
          16,
          24,
          weight: main ? 600 : 400,
          color: main ? scheme.onPick : scheme.foreground,
        ),
      ),
      if (note.isNotEmpty)
        Text(
          note,
          key: Key('note-$sourceId'),
          style: words(
            14,
            20,
            color: main ? scheme.onPick : scheme.mutedForeground,
          ),
        ),
    ],
  );
}
