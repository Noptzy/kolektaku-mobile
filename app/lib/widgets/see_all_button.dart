import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/kolektaku_tokens.dart';
import '../core/theme/screen_room.dart';
import 'pressable.dart';

const _height = 36.0;
const _narrowWidth = 46.0;

class SeeAllButton extends StatelessWidget {
  const SeeAllButton({super.key, required this.title, required this.onTap});

  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final scheme = ShadTheme.of(context).colorScheme;
    return Pressable(
      onTap: onTap,
      label: 'Lihat semua $title',
      child: ExcludeSemantics(
        child: Container(
          width: wide ? null : _narrowWidth,
          height: _height,
          alignment: wide ? null : Alignment.center,
          padding: wide
              ? const EdgeInsets.symmetric(horizontal: Spacing.lg)
              : null,
          decoration: BoxDecoration(
            color: scheme.primary,
            borderRadius: Radii.chipShape,
          ),
          child: wide
              ? Center(
                  widthFactor: 1,
                  child: Text(
                    'Lihat semua',
                    maxLines: 1,
                    style: words(
                      14,
                      20,
                      weight: 600,
                      color: scheme.primaryForeground,
                    ),
                  ),
                )
              : Icon(AppIcons.right, size: 20, color: scheme.primaryForeground),
        ),
      ),
    );
  }
}
