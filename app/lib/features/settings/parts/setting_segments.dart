import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../core/theme/kolektaku_text.dart';
import '../../../core/theme/kolektaku_tokens.dart';
import '../../../widgets/squash_group.dart';
import '../../../widgets/touch_feel.dart';
import '../settings_labels.dart';
import 'wished_width.dart';

const _inset = 4.0;
const _height = 40.0;
const _sideRoom = 22.0;
const _leastRoom = 8.0;
const _steps = [13.0, 16.0, 19.0, 23.0, 27.0];

class SettingSegments<T> extends StatelessWidget {
  const SettingSegments({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.stepped = false,
  });

  final Options<T> options;
  final T value;
  final ValueChanged<T> onChanged;
  final bool stepped;

  TextStyle _style(int index) => words(
    stepped ? _steps[index.clamp(0, _steps.length - 1)] : 14,
    stepped ? 30 : 20,
    weight: 500,
  );

  String _face(int index) => stepped ? 'A' : options[index].$2;

  double _widthOf(BuildContext context, int index) =>
      TextPainter.computeWidth(
        text: TextSpan(text: _face(index), style: _style(index)),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      ) +
      _sideRoom;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final widths = [
      for (var index = 0; index < options.length; index++)
        stepped ? _height + _inset * 2 : _widthOf(context, index),
    ];
    final wished = widths.fold(_inset * 2, (sum, one) => sum + one);
    return WishedWidth(
      width: wished.ceilToDouble(),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.highest,
          borderRadius: Radii.chipShape,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _inset),
          child: SquashGroup(
            count: options.length,
            selected: options.indexWhere((option) => option.$1 == value),
            look: SquashLook(color: scheme.pick),
            builder: (mark) => Row(
              children: [
                for (final (index, option) in options.indexed)
                  Expanded(
                    flex: (widths[index] * 10).round(),
                    child: _segment(context, index, option, mark),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _segment(
    BuildContext context,
    int index,
    (T, String) option,
    SquashMark mark,
  ) {
    final scheme = ShadTheme.of(context).colorScheme;
    final chosen = option.$1 == value;
    return Semantics(
      selected: chosen,
      child: TouchFeel(
        key: Key('segment-${option.$2}'),
        label: option.$2,
        onTap: () => onChanged(option.$1),
        builder: (context, {required pressed, required hovered}) => Padding(
          padding: const EdgeInsets.symmetric(vertical: _inset),
          child: mark(
            index,
            SizedBox(
              height: _height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _leastRoom),
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: AnimatedDefaultTextStyle(
                      duration: Motion.regular,
                      style: _style(index).copyWith(
                        color: chosen
                            ? scheme.onPick
                            : hovered
                            ? scheme.foreground
                            : scheme.mutedForeground,
                      ),
                      child: ExcludeSemantics(
                        child: Text(_face(index), maxLines: 1),
                      ),
                    ),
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
