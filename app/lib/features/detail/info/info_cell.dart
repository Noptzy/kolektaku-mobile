import 'package:flutter/widgets.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import '../../../core/theme/kolektaku_color_scheme.dart';
import '../../../widgets/touch_feel.dart';
import 'info_grid.dart';
import 'info_rows.dart';

typedef InfoDoor = VoidCallback? Function(InfoRow row, String value);

class InfoCell extends StatelessWidget {
  const InfoCell({super.key, required this.row, required this.doorOf});

  final InfoRow row;
  final InfoDoor? doorOf;

  @override
  Widget build(BuildContext context) {
    final scheme = ShadTheme.of(context).colorScheme;
    final style = infoValueStyle(scheme.foreground);
    final doors = [for (final one in row.values) doorOf?.call(row, one)];
    return NamedFact(
      name: row.name,
      child: doors.every((door) => door == null)
          ? Text(row.text, style: style)
          : Wrap(
              children: [
                for (final (index, value) in row.values.indexed)
                  _value(value, doors[index], index, style, scheme),
              ],
            ),
    );
  }

  Widget _value(
    String value,
    VoidCallback? door,
    int index,
    TextStyle style,
    ShadColorScheme scheme,
  ) {
    final comma = index < row.values.length - 1 ? ', ' : '';
    if (door == null) return Text('$value$comma', style: style);
    return TouchFeel(
      key: Key('info-${row.field.name}-$value'),
      onTap: door,
      builder: (context, {required pressed, required hovered}) => Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: value,
              style: TextStyle(
                color: hovered ? scheme.primary : null,
                decoration: row.field == InfoField.source
                    ? null
                    : TextDecoration.underline,
                decorationColor: scheme.outline,
              ),
            ),
            TextSpan(text: comma),
          ],
        ),
        style: style,
      ),
    );
  }
}
