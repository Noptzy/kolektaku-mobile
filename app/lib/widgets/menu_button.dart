import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/theme/app_icons.dart';
import '../core/theme/kolektaku_text.dart';
import 'anchored_menu.dart';
import 'touch_feel.dart';

const _height = 44.0;
const _leastWidth = 132.0;

class MenuButton<T extends Object> extends StatelessWidget {
  const MenuButton({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onPicked,
    this.shape = const BorderRadius.all(Radius.circular(22)),
  });

  final String label;
  final List<(T, String)> options;
  final T selected;
  final ValueChanged<T> onPicked;
  final BorderRadius shape;

  Future<void> _open(BuildContext context) async {
    final picked = await showAnchoredMenu<T>(
      context,
      label: label,
      choices: [
        for (final (value, name) in options)
          (value: value, label: name, chosen: value == selected),
      ],
    );
    if (picked != null) onPicked(picked);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final name = options.firstWhere((one) => one.$1 == selected).$2;
    return TouchFeel(
      onTap: () => _open(context),
      label: '$label: $name',
      builder: (context, {required pressed, required hovered}) => Container(
        height: _height,
        constraints: const BoxConstraints(minWidth: _leastWidth),
        padding: const EdgeInsets.only(left: 18, right: 12),
        decoration: BoxDecoration(color: scheme.secondary, borderRadius: shape),
        child: IntrinsicWidth(
          child: Row(
            spacing: 10,
            children: [
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    name,
                    maxLines: 1,
                    style: words(
                      15,
                      20,
                      weight: 600,
                      even: true,
                      color: scheme.foreground,
                    ),
                  ),
                ),
              ),
              RotatedBox(
                quarterTurns: 1,
                child: Icon(AppIcons.right, size: 20, color: scheme.foreground),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
