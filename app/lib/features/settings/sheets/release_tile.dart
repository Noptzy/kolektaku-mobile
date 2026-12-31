import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/touch_feel.dart';
import '../release_notes.dart';

const _plate = Color(0x0DFFFFFF);
const _litPlate = Color(0x1AFFFFFF);
const _openTime = Duration(milliseconds: 300);

class ReleaseTile extends StatelessWidget {
  const ReleaseTile({
    super.key,
    required this.note,
    required this.open,
    required this.onTap,
  });

  final ReleaseNote note;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final time = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : _openTime;
    return Semantics(
      expanded: open,
      child: TouchFeel(
        key: Key('release-${note.version}'),
        onTap: onTap,
        builder: (context, {required pressed, required hovered}) =>
            AnimatedContainer(
              duration: Motion.quick,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: hovered || pressed ? _litPlate : _plate,
                borderRadius: BorderRadius.circular(Radii.joint),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _head(scheme, time),
                  const SizedBox(height: Spacing.xs),
                  Text(
                    note.summary,
                    style: words(
                      14,
                      20,
                      color: open ? scheme.foreground : scheme.mutedForeground,
                    ),
                  ),
                  ClipRect(
                    child: AnimatedSize(
                      duration: time,
                      curve: Motion.out,
                      alignment: Alignment.topCenter,
                      child: open
                          ? _Parts(parts: note.parts)
                          : const SizedBox(width: double.infinity),
                    ),
                  ),
                ],
              ),
            ),
      ),
    );
  }

  Widget _head(ShadColorScheme scheme, Duration time) => Row(
    spacing: 10,
    children: [
      Text(
        note.version,
        style: words(
          22,
          28,
          weight: 700,
          spacing: -0.3,
          even: true,
          color: scheme.foreground,
        ),
      ),
      Expanded(
        child: Text(
          note.date,
          style: words(14, 20, color: scheme.mutedForeground),
        ),
      ),
      AnimatedRotation(
        turns: open ? 0.25 : 0,
        duration: time,
        curve: Motion.out,
        child: Icon(AppIcons.right, size: 20, color: scheme.mutedForeground),
      ),
    ],
  );
}

class _Parts extends StatelessWidget {
  const _Parts({required this.parts});

  final List<ReleasePart> parts;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (:name, :items) in parts) ...[
          const SizedBox(height: Spacing.lg),
          Text(name, style: words(14, 20, weight: 600, color: scheme.primary)),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                item,
                style: words(14, 20, color: scheme.mutedForeground),
              ),
            ),
        ],
      ],
    );
  }
}
