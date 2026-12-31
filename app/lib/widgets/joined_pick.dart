import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../core/number_text.dart';
import '../core/theme/kolektaku_color_scheme.dart';
import '../core/theme/kolektaku_text.dart';
import '../core/theme/screen_room.dart';
import 'joined_cell.dart';

typedef JoinedOption<T> = ({T value, String label, int? count});

const _wordGap = 7.0;
const _inset = 12.0;
const _wideInset = 18.0;
const _leastInset = 4.0;

List<double>? joinedWidths(List<double> contents, double room) {
  final words = contents.fold(0.0, (sum, one) => sum + one);
  final spare = room - words - _inset * 2 * contents.length;
  if (spare >= 0) {
    final share = spare / contents.length;
    return [for (final one in contents) one + _inset * 2 + share];
  }
  final widths = [
    for (final one in contents) one + _inset * 2 + spare * one / words,
  ];
  for (final (index, width) in widths.indexed) {
    if (width < contents[index] + _leastInset * 2) return null;
  }
  return widths;
}

class JoinedPick<T> extends StatelessWidget {
  const JoinedPick({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
  });

  final List<JoinedOption<T>> options;
  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    if (wide) return _row(wide: true);
    return LayoutBuilder(
      builder: (context, box) {
        final widths = joinedWidths([
          for (final option in options)
            _JoinedWords.widthOf(context, option.label, option.count),
        ], box.maxWidth - joinedGap * (options.length - 1));
        if (widths != null) return _row(wide: false, widths: widths);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: _row(wide: false),
        );
      },
    );
  }

  Widget _row({required bool wide, List<double>? widths}) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: joinedGap,
    children: [
      for (final (index, option) in options.indexed)
        SizedBox(
          width: widths?[index],
          child: JoinedCell(
            first: index == 0,
            last: index == options.length - 1,
            selected: option.value == selected,
            label: [
              option.label,
              if (option.count case final count?) groupedNumber(count),
            ].join(', '),
            padding: widths != null
                ? 0
                : wide
                ? _wideInset
                : _inset,
            onTap: () => onChanged(option.value),
            child: _JoinedWords(
              label: option.label,
              count: option.count,
              selected: option.value == selected,
            ),
          ),
        ),
    ],
  );
}

class _JoinedWords extends StatelessWidget {
  const _JoinedWords({
    required this.label,
    required this.count,
    required this.selected,
  });

  final String label;
  final int? count;
  final bool selected;

  static TextStyle _name({required bool wide}) =>
      words(wide ? 15 : 14, 20, weight: 600);

  static TextStyle _number({required bool wide}) =>
      words(wide ? 14 : 13, 20, weight: 500, even: true);

  static double widthOf(BuildContext context, String label, int? count) {
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text, TextStyle style) => TextPainter.computeWidth(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    );
    final name = measure(label, _name(wide: false));
    if (count == null) return name;
    return name +
        _wordGap +
        measure(groupedNumber(count), _number(wide: false));
  }

  @override
  Widget build(BuildContext context) {
    final wide = ScreenRoom.of(context).wide;
    final scheme = ShadTheme.of(context).colorScheme;
    final amount = count;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: _wordGap,
      children: [
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: _name(wide: wide).copyWith(
            color: selected ? scheme.onPrimaryContainer : scheme.foreground,
          ),
        ),
        if (amount != null)
          Text(
            groupedNumber(amount),
            maxLines: 1,
            softWrap: false,
            style: _number(wide: wide).copyWith(
              color: selected
                  ? scheme.onPrimaryContainer
                  : scheme.mutedForeground,
            ),
          ),
      ],
    );
  }
}
