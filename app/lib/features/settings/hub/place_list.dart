import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/squash_group.dart';
import '../../../widgets/touch_feel.dart';
import '../settings_pages.dart';

class PlaceList extends StatelessWidget {
  const PlaceList({super.key, required this.page, required this.onPage});

  final SettingsPage page;
  final ValueChanged<SettingsPage> onPage;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final shown = SettingsPage.shown;
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: scheme.card,
        borderRadius: BorderRadius.circular(30),
      ),
      child: SquashGroup(
        count: shown.length,
        selected: shown.indexOf(page),
        look: SquashLook(color: scheme.pick),
        builder: (mark) => Column(
          spacing: 4,
          children: [
            for (final (index, one) in shown.indexed)
              mark(
                index,
                _Place(page: one, chosen: one == page, onTap: onPage),
              ),
          ],
        ),
      ),
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.page, required this.chosen, required this.onTap});

  final SettingsPage page;
  final bool chosen;
  final ValueChanged<SettingsPage> onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return Semantics(
      selected: chosen,
      child: TouchFeel(
        key: Key('settings-row-${page.slug}'),
        onTap: () => onTap(page),
        builder: (context, {required pressed, required hovered}) {
          final ink = chosen
              ? scheme.onPick
              : hovered
              ? scheme.foreground
              : scheme.mutedForeground;
          return SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                spacing: 14,
                children: [
                  Icon(page.icon, size: 24, color: ink),
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: Motion.regular,
                      style: words(
                        16,
                        24,
                        weight: 500,
                        spacing: 0.15,
                        color: ink,
                      ),
                      child: Text(page.title, maxLines: 1),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
