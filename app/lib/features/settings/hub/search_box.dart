import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/touch_feel.dart';

const _height = 52.0;

class SettingSearchBox extends StatelessWidget {
  const SettingSearchBox({
    super.key,
    required this.controller,
    required this.focus,
    required this.onClear,
  });

  final TextEditingController controller;
  final FocusNode focus;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final text = words(16, 24, color: scheme.foreground);
    return ListenableBuilder(
      listenable: Listenable.merge([controller, focus]),
      builder: (context, _) => AnimatedContainer(
        duration: Motion.quick,
        height: _height,
        padding: const EdgeInsets.only(left: 16, right: 4),
        foregroundDecoration: ShapeDecoration(
          shape: StadiumBorder(
            side: focus.hasFocus
                ? BorderSide(color: scheme.primary, width: 2)
                : BorderSide.none,
          ),
        ),
        decoration: ShapeDecoration(
          color: scheme.secondary,
          shape: const StadiumBorder(),
        ),
        child: Row(
          spacing: Spacing.md,
          children: [
            Icon(AppIcons.search, size: 24, color: scheme.mutedForeground),
            Expanded(
              child: ShadInput(
                key: const Key('settings-search'),
                controller: controller,
                focusNode: focus,
                padding: EdgeInsets.zero,
                decoration: ShadDecoration.none,
                placeholder: const Text('Cari setelan'),
                placeholderStyle: text.copyWith(color: scheme.mutedForeground),
                style: text,
                textInputAction: TextInputAction.search,
              ),
            ),
            if (controller.text.isNotEmpty)
              TouchFeel(
                key: const Key('settings-search-clear'),
                label: 'Kosongkan pencarian',
                onTap: onClear,
                builder: (context, {required pressed, required hovered}) =>
                    SizedBox.square(
                      dimension: 44,
                      child: Icon(
                        AppIcons.close,
                        size: 22,
                        color: hovered
                            ? scheme.foreground
                            : scheme.mutedForeground,
                      ),
                    ),
              ),
          ],
        ),
      ),
    );
  }
}
