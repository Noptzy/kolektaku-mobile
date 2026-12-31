import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/touch_feel.dart';
import '../swatch_row.dart' show Swatch;
import 'wished_width.dart';

const _perRow = 5;
const _wish = 52.0;
const _height = 48.0;
const _darkMark = Color(0xFF16130A);
const _lightMark = Color(0xFFFFFFFF);

class SettingSwatches<T> extends StatelessWidget {
  const SettingSwatches({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });

  final List<Swatch<T>> options;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final across = options.length < _perRow ? options.length : _perRow;
    return WishedWidth(
      width: across * _wish + (across - 1) * Spacing.sm,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: Spacing.sm,
        children: [
          for (var start = 0; start < options.length; start += across)
            Row(
              spacing: Spacing.sm,
              children: [
                for (var index = start; index < start + across; index++)
                  Expanded(
                    child: index < options.length
                        ? _swatch(options[index])
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _swatch(Swatch<T> option) {
    final (own, color, label) = option;
    final chosen = own == value;
    return Semantics(
      selected: chosen,
      child: TouchFeel(
        key: Key('swatch-$own'),
        label: label,
        onTap: () => onChanged(own),
        builder: (context, {required pressed, required hovered}) =>
            _Pill(color: color, chosen: chosen, lit: hovered, held: pressed),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.color,
    required this.chosen,
    required this.lit,
    required this.held,
  });

  final Color color;
  final bool chosen;
  final bool lit;
  final bool held;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    return AnimatedScale(
      scale: held ? 0.95 : 1,
      duration: Motion.quick,
      curve: Motion.out,
      child: AnimatedContainer(
        duration: Motion.regular,
        height: _height,
        padding: const EdgeInsets.all(Spacing.xs),
        decoration: ShapeDecoration(
          shape: StadiumBorder(
            side: BorderSide(
              width: 2,
              color: chosen
                  ? scheme.foreground
                  : lit
                  ? scheme.outline
                  : const Color(0x00000000),
            ),
          ),
        ),
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: color,
            shape: const StadiumBorder(
              side: BorderSide(color: Color(0x33FFFFFF)),
            ),
          ),
          child: Center(
            child: AnimatedOpacity(
              opacity: chosen ? 1 : 0,
              duration: Motion.quick,
              child: Icon(
                AppIcons.check,
                size: 22,
                color: color.computeLuminance() > 0.35 ? _darkMark : _lightMark,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
